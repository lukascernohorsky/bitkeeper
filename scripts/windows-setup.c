/* SPDX-License-Identifier: Apache-2.0
 * Native bootstrap for the private Tcl/Tk setup UI. No system Tcl or
 * PowerShell is needed to install; Windows inbox UCRT is sufficient
 * for this launcher. The packaged Tcl/Tk DLLs use a static CRT.
 */
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <shellapi.h>
#include <wchar.h>

#define CAP 32768
#include "windows-inventory.h"
static wchar_t root[CAP], wish[CAP], script[CAP], command[CAP];
static wchar_t systemdir[CAP], windowsdir[CAP], path[CAP];
static size_t used;
static int diagnostic;

static int fail(const wchar_t *message, int code)
{
    if (!diagnostic)
        MessageBoxW(NULL, message, L"BitKeeper Setup", MB_OK | MB_ICONERROR);
    return code;
}

static int join_path(wchar_t *out, const wchar_t *base, const wchar_t *tail)
{
    size_t n = wcslen(base), m = wcslen(tail);
    if (n + m + 2 > CAP) return 0;
    wcscpy(out, base);
    if (!n || out[n - 1] != L'\\') out[n++] = L'\\';
    wcscpy(out + n, tail);
    return 1;
}

#include "windows-shell.h"

static int put(wchar_t ch)
{
    if (used >= CAP - 1) return 0;
    command[used++] = ch;
    command[used] = L'\0';
    return 1;
}

/* Quote one argv element using the Windows CRT backslash/quote rules.
 * No cmd.exe or shell expansion, including for archive paths with spaces.
 */
static int append_arg(const wchar_t *arg)
{
    size_t slashes;
    if (used && !put(L' ')) return 0;
    if (!put(L'"')) return 0;
    for (;;) {
        slashes = 0;
        while (*arg == L'\\') {
            ++slashes;
            ++arg;
        }
        if (*arg == L'"' || *arg == L'\0') {
            for (size_t i = 0; i < slashes; ++i)
                if (!put(L'\\')) return 0;
        }
        for (size_t i = 0; i < slashes; ++i)
            if (!put(L'\\')) return 0;
        if (*arg == L'\0') break;
        if (*arg == L'"' && !put(L'\\')) return 0;
        if (!put(*arg++)) return 0;
    }
    return put(L'"');
}

static int regular_file(const wchar_t *name)
{
    DWORD a = GetFileAttributesW(name);
    return a != INVALID_FILE_ATTRIBUTES && !(a & FILE_ATTRIBUTE_DIRECTORY);
}

int WINAPI wWinMain(HINSTANCE instance, HINSTANCE previous, wchar_t *ignored,
                    int show)
{
    int argc, rc = 1;
    wchar_t **argv = CommandLineToArgvW(GetCommandLineW(), &argc);
    DWORD length, code = 1;
    wchar_t *last;
    STARTUPINFOW si = {0};
    PROCESS_INFORMATION pi = {0};
    static const wchar_t *const clear[] = {
        L"TCL_LIBRARY", L"TK_LIBRARY", L"TCLLIBPATH",
        L"TCL_PACKAGE_PATH", L"BK_TCLSH", L"BK_WISH"
    };
    (void)instance;
    (void)previous;
    (void)ignored;
    (void)show;
    if (!argv) return fail(L"Cannot read setup arguments.", 2);
    if (argc == 3 && (!wcscmp(argv[1], L"--inventory") ||
                      !wcscmp(argv[1], L"--check-directory"))) {
        rc = inventory(argv[2], !wcscmp(argv[1], L"--check-directory"));
        LocalFree(argv);
        return rc;
    }
    length = GetModuleFileNameW(NULL, root, CAP);
    if (!length || length >= CAP || !(last = wcsrchr(root, L'\\'))) {
        rc = fail(L"Cannot locate the extracted BitKeeper package.", 2);
        goto done;
    }
    int portable_entry = !_wcsicmp(last + 1, L"portable.exe");
    /* Preserve C:\ when the executable is at a drive root. */
    if (last == root + 2 && root[1] == L':') last[1] = L'\0';
    else *last = L'\0';
    if (portable_entry) {
        int test = argc == 2 && !wcscmp(argv[1], L"--check");
        rc = (argc == 1 || test) ? terminal(NULL, test ? 2 : 1) : 1;
        LocalFree(argv);
        if (rc && !test) return fail(L"Cannot open portable mode. Extract the complete GUI "
            L"archive to a writable folder without a semicolon.", 1);
        return rc;
    }
    if (argc == 5 && !wcscmp(argv[1], L"--shortcut")) {
        rc = shortcut(argv[2], argv[3], argv[4]);
        LocalFree(argv);
        return rc;
    }
    if (argc == 2 && (!wcscmp(argv[1], L"--programs") || !wcscmp(argv[1], L"--desktop"))) {
        rc = user_folder(!wcscmp(argv[1], L"--desktop"));
        LocalFree(argv);
        return rc;
    }
    if ((argc == 2 && !wcscmp(argv[1], L"--portable")) ||
        ((argc == 2 || argc == 3) && !wcscmp(argv[1], L"--terminal"))) {
        rc = terminal(argc == 3 ? argv[2] : NULL, !wcscmp(argv[1], L"--portable"));
        LocalFree(argv);
        return rc;
    }
    diagnostic = argc > 1 && (!wcscmp(argv[1], L"--smoke") ||
                              !wcscmp(argv[1], L"--self-test"));
    if ((argc != 1) &&
        !(argc == 2 && !wcscmp(argv[1], L"--remove")) &&
        !(argc == 3 && !wcscmp(argv[1], L"--finish-remove")) &&
        !(argc == 3 && !wcscmp(argv[1], L"--smoke")) &&
        !(argc == 3 && !wcscmp(argv[1], L"--self-test"))) {
        rc = fail(L"Invalid setup arguments. Open setup.exe without arguments.", 2);
        goto done;
    }
    if (!join_path(wish, root, L"runtime\\bin\\wish.exe") ||
        !join_path(script, root, L"installer\\setup.tcl") ||
        !regular_file(wish) || !regular_file(script)) {
        rc = fail(L"BitKeeper's private Tcl/Tk setup files are missing. "
                  L"Extract the complete GUI archive into one directory.", 3);
        goto done;
    }
    length = GetSystemDirectoryW(systemdir, CAP);
    if (!length || length >= CAP) goto done;
    length = GetWindowsDirectoryW(windowsdir, CAP);
    if (!length || length >= CAP ||
        wcslen(systemdir) + wcslen(windowsdir) + 2 > CAP) goto done;
    wcscpy(path, systemdir);
    wcscat(path, L";");
    wcscat(path, windowsdir);
    if (!SetEnvironmentVariableW(L"PATH", path)) goto done;
    for (size_t i = 0; i < sizeof(clear)/sizeof(clear[0]); ++i) {
        if (!SetEnvironmentVariableW(clear[i], NULL) &&
            GetLastError() != ERROR_ENVVAR_NOT_FOUND) goto done;
    }
    if (!append_arg(wish) || !append_arg(script)) goto done;
    for (int i = 1; i < argc; ++i)
        if (!append_arg(argv[i])) goto done;

    /* Avoid a loader error dialog before we can report the actual problem.
     * The child inherits this error mode and the isolated environment.
     */
    SetErrorMode(SEM_FAILCRITICALERRORS | SEM_NOGPFAULTERRORBOX |
                 SEM_NOOPENFILEERRORBOX);
    si.cb = sizeof(si);
    if (!CreateProcessW(wish, command, NULL, NULL, FALSE, 0,
                        NULL, systemdir, &si, &pi)) {
        DWORD error = GetLastError();
        if (error == ERROR_MOD_NOT_FOUND || error == ERROR_DLL_NOT_FOUND)
            rc = fail(L"Missing Tcl/Tk DLL. Extract the complete GUI archive again.", 5);
        else
            rc = fail(L"Cannot start BitKeeper's bundled Tcl/Tk executable. "
                      L"Check that the archive matches your Windows architecture.", 4);
        goto done;
    }
    CloseHandle(pi.hThread);
    if (WaitForSingleObject(pi.hProcess, INFINITE) == WAIT_OBJECT_0)
        GetExitCodeProcess(pi.hProcess, &code);
    CloseHandle(pi.hProcess);
    if (code == 0) rc = 0;
    else if (code == 0xC0000135UL) {
        rc = fail(L"A DLL is missing. Extract the complete GUI archive again.", 5);
    } else {
        rc = fail(L"BitKeeper Setup could not finish. Verify the archive and "
                  L"your Windows architecture.", 6);
    }
done:
    LocalFree(argv);
    if (rc == 1) return fail(L"Cannot prepare the private setup environment.", rc);
    return rc;
}
