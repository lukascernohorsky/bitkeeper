/* SPDX-License-Identifier: Apache-2.0
 * Narrow shell operations for the Tcl installer. No registry writes here.
 */
#include <shlobj.h>

static int shortcut(const wchar_t *dest, const wchar_t *exe, const wchar_t *args)
{
    IShellLinkW *link = NULL;
    IPersistFile *file = NULL;
    if (GetFileAttributesW(dest) != INVALID_FILE_ATTRIBUTES ||
        GetLastError() != ERROR_FILE_NOT_FOUND) return 1;
    HRESULT hr = CoInitializeEx(NULL, COINIT_APARTMENTTHREADED);
    if (FAILED(hr)) return 1;
    hr = CoCreateInstance(&CLSID_ShellLink, NULL, CLSCTX_INPROC_SERVER,
        &IID_IShellLinkW, (void **)&link);
    if (SUCCEEDED(hr)) hr = link->lpVtbl->SetPath(link, exe);
    if (SUCCEEDED(hr)) hr = link->lpVtbl->SetArguments(link, args);
    if (SUCCEEDED(hr)) hr = link->lpVtbl->QueryInterface(link, &IID_IPersistFile, (void **)&file);
    if (SUCCEEDED(hr)) hr = file->lpVtbl->Save(file, dest, TRUE);
    if (file) file->lpVtbl->Release(file);
    if (link) link->lpVtbl->Release(link);
    CoUninitialize();
    return FAILED(hr) ? 1 : 0;
}

static int user_folder(int desktop)
{
    PWSTR dir = NULL;
    DWORD written;
    if (FAILED(SHGetKnownFolderPath(desktop ? &FOLDERID_Desktop : &FOLDERID_Programs,
            0, NULL, &dir))) return 1;
    int n = WideCharToMultiByte(CP_UTF8, WC_ERR_INVALID_CHARS, dir, -1,
        record, sizeof(record), NULL, NULL);
    CoTaskMemFree(dir);
    return !(n > 1 && WriteFile(GetStdHandle(STD_OUTPUT_HANDLE), record,
        (DWORD)n-1, &written, NULL) && written == (DWORD)n-1);
}

/* Open an interactive console with a process-local PATH. The directory
 * argument is passed as cwd, never interpolated into a shell command. */
static int terminal(const wchar_t *cwd, int portable)
{
    STARTUPINFOW si = {0};
    PROCESS_INFORMATION pi;
    static wchar_t exe[CAP], data[CAP], buf[CAP];
    DWORD n = GetSystemDirectoryW(systemdir, CAP);
    if (!n || n >= CAP || !join_path(exe, systemdir, L"cmd.exe")) return 1;
    if (wcschr(root, L';')) return 1;
    if (portable) {
        if (!SetEnvironmentVariableW(L"BK_PORTABLE", L"1")) return 1;
        if (!join_path(buf, root, L"bk.exe") || GetFileAttributesW(buf) == INVALID_FILE_ATTRIBUTES)
            return 1;
        const wchar_t *names[] = {L"HOME", L"USERPROFILE", L"APPDATA",
            L"LOCALAPPDATA", L"TEMP", L"TMP", L"BK_TEST_HOME"};
        if (wcslen(root) + 6 > CAP) return 1;
        wcscpy(data, root);
        wcscat(data, L".data");
        if (!CreateDirectoryW(data, NULL) && GetLastError() != ERROR_ALREADY_EXISTS) return 1;
        if (inventory(data, 1)) return 1;
        for (size_t i = 0; i < sizeof(names)/sizeof(names[0]); ++i)
            if (!SetEnvironmentVariableW(names[i], data)) return 1;
        cwd = data;
    }
    buf[0] = 0;
    n = GetEnvironmentVariableW(L"PATH", buf, CAP);
    if (n >= CAP || wcslen(root) + n + 2 > CAP) return 1;
    wcscpy(path, root);
    wcscat(path, L";");
    wcscat(path, buf);
    if (!SetEnvironmentVariableW(L"PATH", path)) return 1;
    si.cb = sizeof(si);
    if (portable == 2) {
        DWORD code = 1;
        wchar_t check[] = L"bk.exe version";
        if (!join_path(exe, root, L"bk.exe") ||
            !CreateProcessW(exe, check, NULL, NULL, TRUE, CREATE_NO_WINDOW,
                NULL, cwd, &si, &pi)) return 11;
        CloseHandle(pi.hThread);
        if (WaitForSingleObject(pi.hProcess, 15000) == WAIT_OBJECT_0)
            GetExitCodeProcess(pi.hProcess, &code);
        CloseHandle(pi.hProcess);
        return code ? 12 : 0;
    }
    wchar_t cmd[] = L"cmd.exe /D /K echo BitKeeper - type bk help";
    if (!CreateProcessW(exe, cmd, NULL, NULL, FALSE, CREATE_NEW_CONSOLE,
            NULL, cwd, &si, &pi)) return 1;
    CloseHandle(pi.hThread);
    CloseHandle(pi.hProcess);
    return 0;
}
