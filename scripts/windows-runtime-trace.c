/* SPDX-License-Identifier: Apache-2.0 */
/* CI-only: record executable images and DLLs loaded by a fresh process tree. */
#define WIN32_LEAN_AND_MEAN
#define _WIN32_WINNT 0x0a00
#include <windows.h>
#include <psapi.h>
#include <stdio.h>
#include <stdlib.h>
#include <wchar.h>

#define PATH_CAP 32768
#define TRACE_ERROR 125
#define WX86_BREAKPOINT ((DWORD)0x4000001f)
static wchar_t path[PATH_CAP];
static wchar_t device[PATH_CAP];
static char utf8[PATH_CAP * 4];

static DWORD report_error(const char *what)
{
    fprintf(stderr, "DLL trace: %s (Windows error %lu)\n", what, GetLastError());
    return TRACE_ERROR;
}

/* The first two words are Windows file paths: quotes may delimit them, but
 * cannot appear in them. Leave the executable and all of its arguments in
 * their original CRT quoting, including any empty arguments. */
static const wchar_t *skip_path(const wchar_t *s)
{
    int quoted = 0;
    while (*s) {
        if (*s == L'"') quoted = !quoted;
        if (!quoted && (*s == L' ' || *s == L'\t')) break;
        ++s;
    }
    while (*s == L' ' || *s == L'\t') ++s;
    return s;
}

static int mapped_path(DWORD pid, const void *base)
{
    HANDLE proc = OpenProcess(PROCESS_QUERY_INFORMATION | PROCESS_VM_READ,
        FALSE, pid);
    DWORD len, drives;
    wchar_t drive[] = L"A:";
    if (!proc) return 0;
    len = K32GetMappedFileNameW(proc, (void *)base, path, PATH_CAP);
    CloseHandle(proc);
    if (!len || len >= PATH_CAP) return 0;
    /* GetMappedFileName returns NT device paths. Translate local volumes
     * only; fail closed if this is not a mapped local filesystem image. */
    drives = GetLogicalDrives();
    for (unsigned int i = 0; i < 26; ++i) {
        size_t prefix;
        if (!(drives & (1UL << i))) continue;
        drive[0] = (wchar_t)(L'A' + i);
        if (!QueryDosDeviceW(drive, device, PATH_CAP)) continue;
        prefix = wcslen(device);
        if (prefix < 2 || prefix >= len || path[prefix] != L'\\' ||
            _wcsnicmp(path, device, prefix)) continue;
        wmemmove(path + 2, path + prefix, len - prefix + 1);
        path[0] = drive[0];
        path[1] = L':';
        return 1;
    }
    return 0;
}

static int log_image(FILE *out, DWORD pid, const char *kind, HANDLE file,
    const void *base)
{
    DWORD len = 0;
    if (file && file != INVALID_HANDLE_VALUE) {
        len = GetFinalPathNameByHandleW(file, path, PATH_CAP,
            FILE_NAME_NORMALIZED | VOLUME_NAME_DOS);
        CloseHandle(file);
    }
    if ((!len || len >= PATH_CAP) && !mapped_path(pid, base)) {
        fprintf(out, "%lu\t%s\t<unresolved>\n", pid, kind);
        fprintf(stderr, "DLL trace: could not resolve %s in process %lu\n",
            kind, pid);
        return 0;
    }
    if (wcspbrk(path, L"\t\r\n") || !WideCharToMultiByte(CP_UTF8,
            WC_ERR_INVALID_CHARS, path, -1, utf8, sizeof(utf8), NULL, NULL)) {
        fprintf(stderr, "DLL trace: invalid module path in process %lu\n", pid);
        return 0;
    }
    return fprintf(out, "%lu\t%s\t%s\n", pid, kind, utf8) >= 0 &&
        fflush(out) == 0;
}

static HANDLE copy_std_handle(DWORD selector)
{
    HANDLE h = GetStdHandle(selector), copy = NULL, self = GetCurrentProcess();
    if (h && h != INVALID_HANDLE_VALUE)
        DuplicateHandle(self, h, self, &copy, 0, TRUE, DUPLICATE_SAME_ACCESS);
    return copy;
}

/* Most CLI calls retain a short deadline. Only the regression harness's
 * separate, explicitly stopped uniq_server needs a longer observation. */
static DWORD trace_timeout(void)
{
    wchar_t value[16], *end;
    DWORD size = GetEnvironmentVariableW(L"BK_RUNTIME_TRACE_TIMEOUT_MS",
        value, ARRAYSIZE(value));
    unsigned long timeout;
    if (!size) return 90000;
    if (size >= ARRAYSIZE(value)) return 0;
    timeout = wcstoul(value, &end, 10);
    if (*end || timeout < 1000 || timeout > 480000) return 0;
    return (DWORD)timeout;
}

static DWORD trace(FILE *out, const wchar_t *exe, wchar_t *line, DWORD timeout)
{
    STARTUPINFOW startup = { 0 };
    PROCESS_INFORMATION process = { 0 };
    DWORD root, active = 0, exit_code = TRACE_ERROR, dlls = 0;
    int paths_ok = 1, root_exited = 0;
    ULONGLONG until;

    startup.cb = sizeof(startup);
    startup.dwFlags = STARTF_USESTDHANDLES;
    startup.hStdInput = copy_std_handle(STD_INPUT_HANDLE);
    startup.hStdOutput = copy_std_handle(STD_OUTPUT_HANDLE);
    startup.hStdError = copy_std_handle(STD_ERROR_HANDLE);
    /* Preserve pipes and console output, but do not require a CI stdin. */
    BOOL started = CreateProcessW(exe, line, NULL, NULL, TRUE, DEBUG_PROCESS,
        NULL, NULL, &startup, &process);
    DWORD error = GetLastError();
    if (startup.hStdInput) CloseHandle(startup.hStdInput);
    if (startup.hStdOutput) CloseHandle(startup.hStdOutput);
    if (startup.hStdError) CloseHandle(startup.hStdError);
    if (!started) {
        SetLastError(error);
        return report_error("CreateProcessW");
    }
    root = process.dwProcessId;
    CloseHandle(process.hThread);
    CloseHandle(process.hProcess);
    /* Kill all children if collection fails or exceeds the fixed deadline. */
    if (!DebugSetProcessKillOnExit(TRUE))
        return report_error("DebugSetProcessKillOnExit");
    until = GetTickCount64() + timeout;
    do {
        DEBUG_EVENT event;
        DWORD disposition = DBG_CONTINUE;
        ULONGLONG now = GetTickCount64();
        if (now >= until) {
            fprintf(stderr, "DLL trace: timeout (root=%lu exited=%d live=%lu)\n",
                root, root_exited, active);
            return TRACE_ERROR;
        }
        if (!WaitForDebugEvent(&event, (DWORD)(until - now))) {
            DWORD error = GetLastError();
            fprintf(stderr, "DLL trace: root=%lu exited=%d live=%lu\n",
                root, root_exited, active);
            SetLastError(error);
            return report_error("WaitForDebugEvent");
        }
        switch (event.dwDebugEventCode) {
        case CREATE_PROCESS_DEBUG_EVENT:
            ++active;
            if (!log_image(out, event.dwProcessId,
                    event.dwProcessId == root ? "root" : "child",
                    event.u.CreateProcessInfo.hFile,
                    event.u.CreateProcessInfo.lpBaseOfImage)) paths_ok = 0;
            break;
        case LOAD_DLL_DEBUG_EVENT:
            ++dlls;
            if (!log_image(out, event.dwProcessId, "dll",
                    event.u.LoadDll.hFile, event.u.LoadDll.lpBaseOfDll))
                paths_ok = 0;
            break;
        case EXCEPTION_DEBUG_EVENT: {
            DWORD code = event.u.Exception.ExceptionRecord.ExceptionCode;
            /* Continue the loader's debugger breakpoints, including WOW64.
             * Leave other exceptions to the normal debuggee handlers. */
            if (code != EXCEPTION_BREAKPOINT && code != WX86_BREAKPOINT)
                disposition = DBG_EXCEPTION_NOT_HANDLED;
            break;
        }
        case EXIT_PROCESS_DEBUG_EVENT:
            --active;
            if (event.dwProcessId == root) {
                exit_code = event.u.ExitProcess.dwExitCode;
                root_exited = 1;
            }
            break;
        }
        if (!ContinueDebugEvent(event.dwProcessId, event.dwThreadId, disposition))
            return report_error("ContinueDebugEvent");
    } while (active);
    if (!paths_ok || !dlls) {
        fprintf(stderr, "DLL trace: incomplete image trace\n");
        return TRACE_ERROR;
    }
    return exit_code;
}

int wmain(int argc, wchar_t **argv)
{
    if (argc < 3) {
        fprintf(stderr, "usage: windows-runtime-trace REPORT EXE [ARG...]\n");
        return TRACE_ERROR;
    }
    DWORD timeout = trace_timeout();
    if (!timeout) {
        fprintf(stderr, "DLL trace: invalid BK_RUNTIME_TRACE_TIMEOUT_MS\n");
        return TRACE_ERROR;
    }
    FILE *out = _wfopen(argv[1], L"ab");
    if (!out) {
        perror("DLL trace report");
        return TRACE_ERROR;
    }
    wchar_t *line = _wcsdup(skip_path(skip_path(GetCommandLineW())));
    DWORD code = line ? trace(out, argv[2], line, timeout) : TRACE_ERROR;
    free(line);
    if (fclose(out) != 0) code = TRACE_ERROR;
    return (int)code;
}
