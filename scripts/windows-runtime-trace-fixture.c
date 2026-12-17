/* SPDX-License-Identifier: Apache-2.0 */
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <stdio.h>
#include <wchar.h>

#ifdef BK_TRACE_FIXTURE_DLL
__declspec(dllexport) int fixture_value(void)
{
    return 23;
}
#else
int wmain(int argc, wchar_t **argv)
{
    if (argc == 2 && !wcscmp(argv[1], L"--child")) {
        wchar_t dll[MAX_PATH];
        DWORD n = GetEnvironmentVariableW(L"BK_TRACE_FIXTURE_DLL", dll, MAX_PATH);
        HMODULE module = n && n < MAX_PATH ? LoadLibraryW(dll) : NULL;
        return module && FreeLibrary(module) ? 23 : 91;
    }
    if (argc != 3 || wcscmp(argv[1], L"argument with spaces") ||
        wcscmp(argv[2], L"tail")) return 92;

    wchar_t path[MAX_PATH], command[] = L"trace-fixture.exe --child";
    DWORD size = GetModuleFileNameW(NULL, path, MAX_PATH);
    STARTUPINFOW startup = { 0 };
    PROCESS_INFORMATION child = { 0 };
    DWORD code = 93;
    startup.cb = sizeof(startup);
    if (!size || size >= MAX_PATH || !CreateProcessW(path, command, NULL,
            NULL, FALSE, 0, NULL, NULL, &startup, &child)) return 94;
    CloseHandle(child.hThread);
    if (WaitForSingleObject(child.hProcess, 10000) != WAIT_OBJECT_0)
        TerminateProcess(child.hProcess, 95);
    else if (!GetExitCodeProcess(child.hProcess, &code))
        code = 96;
    CloseHandle(child.hProcess);
    if (code == 23) puts("BK_WINDOWS_TRACE_FIXTURE_OK");
    return (int)code;
}
#endif
