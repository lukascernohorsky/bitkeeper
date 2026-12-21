/* SPDX-License-Identifier: Apache-2.0
 * Single-file Windows setup. See package-windows.ps1 for the overlay writer.
 * The SHA-256 trailer detects damaged downloads, not publisher identity.
 */
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <shellapi.h>
#include <bcrypt.h>
#include <stdlib.h>
#include <stdio.h>
#include <wchar.h>
#include <string.h>

typedef struct entry {
    struct entry *next;
    int directory;
    wchar_t path[MAX_PATH];
} entry;

static DWORD read32(const BYTE *p)
{
    DWORD n;
    memcpy(&n, p, sizeof(n));
    return n;
}

/* Each parent must have been created earlier. Reject absolute paths,
 * ADS, traversal, embedded NULs and ambiguous Win32 path components. */
static int valid(const wchar_t *s, int length)
{
    int start = 0;
    for (int i = 0; i <= length; ++i) {
        if (i == length || s[i] == L'\\') {
            if (i == start || s[i-1] == L'.' || s[i-1] == L' ') return 0;
            start = i + 1;
        } else if (s[i] < 32 || wcschr(L"/:*?\"<>|", s[i])) return 0;
    }
    return 1;
}

static int unpack(const BYTE *p, DWORD left, const wchar_t *dir, entry **list)
{
    size_t prefix = wcslen(dir) + 1;
    while (left) {
        if (left < 8) return 0;
        DWORD bytes = read32(p), size = read32(p + 4);
        p += 8;
        left -= 8;
        if (!bytes || bytes > left || bytes > MAX_PATH * 4) return 0;
        entry *e = calloc(1, sizeof(*e));
        if (!e) return 0;
        wcscpy(e->path, dir);
        wcscat(e->path, L"\\");
        int n = MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS,
            (const char *)p, (int)bytes, e->path + prefix, (int)(MAX_PATH-prefix-1));
        if (!n || !valid(e->path + prefix, n)) { free(e); return 0; }
        p += bytes;
        left -= bytes;
        e->directory = size == MAXDWORD;
        HANDLE f = INVALID_HANDLE_VALUE;
        if (e->directory) {
            if (!CreateDirectoryW(e->path, NULL)) { free(e); return 0; }
        } else {
            if (size > left) { free(e); return 0; }
            f = CreateFileW(e->path, GENERIC_WRITE, 0, NULL, CREATE_NEW,
                FILE_ATTRIBUTE_NORMAL, NULL);
            if (f == INVALID_HANDLE_VALUE) { free(e); return 0; }
        }
        e->next = *list;
        *list = e;
        if (!e->directory) {
            DWORD written = 0;
            BOOL ok = WriteFile(f, p, size, &written, NULL);
            if (!CloseHandle(f) || !ok || written != size) return 0;
            p += size;
            left -= size;
        }
    }
    return 1;
}

static DWORD run(const wchar_t *dir, const wchar_t *test)
{
    wchar_t exe[MAX_PATH], cmd[3 * MAX_PATH];
    STARTUPINFOW si = {0};
    PROCESS_INFORMATION pi;
    DWORD code = 1;
    si.cb = sizeof(si);
    swprintf(exe, MAX_PATH, L"%ls\\setup.exe", dir);
    if (test) {
        if (!*test || wcslen(test) >= MAX_PATH || wcschr(test, L'"') ||
            test[wcslen(test)-1] == L'\\') return 1;
        swprintf(cmd, 3 * MAX_PATH, L"\"%ls\" --self-test \"%ls\"", exe, test);
    } else swprintf(cmd, 3 * MAX_PATH, L"\"%ls\"", exe);
    if (!SetEnvironmentVariableW(L"BK_SETUP_TEMPORARY", L"1") ||
        !CreateProcessW(exe, cmd, NULL, NULL, FALSE, 0, NULL, dir, &si, &pi)) return 1;
    CloseHandle(pi.hThread);
    if (WaitForSingleObject(pi.hProcess, INFINITE) == WAIT_OBJECT_0)
        GetExitCodeProcess(pi.hProcess, &code);
    CloseHandle(pi.hProcess);
    return code;
}

/* The security directory uses a file offset, not an RVA. The file is
 * our own executable, so IMAGE_NT_HEADERS matches its PE32/PE32+ ABI.
 * Locate the overlay boundary only. Windows verifies publisher trust. */
static DWORD overlay_end(const BYTE *image, DWORD size)
{
    IMAGE_DOS_HEADER dos;
    IMAGE_NT_HEADERS nt;
    if (size < sizeof(dos)) return 0;
    memcpy(&dos, image, sizeof(dos));
    DWORD pe = (DWORD)dos.e_lfanew;
    if (dos.e_magic != IMAGE_DOS_SIGNATURE || pe < sizeof(dos) ||
        pe > size || size - pe < sizeof(nt)) return 0;
    memcpy(&nt, image + pe, sizeof(nt));
    if (nt.Signature != IMAGE_NT_SIGNATURE ||
        nt.FileHeader.SizeOfOptionalHeader < sizeof(nt.OptionalHeader) ||
        nt.OptionalHeader.Magic != IMAGE_NT_OPTIONAL_HDR_MAGIC ||
        nt.OptionalHeader.NumberOfRvaAndSizes <= IMAGE_DIRECTORY_ENTRY_SECURITY)
        return 0;
    IMAGE_DATA_DIRECTORY cert =
        nt.OptionalHeader.DataDirectory[IMAGE_DIRECTORY_ENTRY_SECURITY];
    DWORD end = cert.VirtualAddress;
    if (!end && !cert.Size) return size;
    if (end < pe + sizeof(nt) || (end & 7) || end > size ||
        cert.Size < 8 || cert.Size != size - end) return 0;
    /* Only the zero alignment bytes immediately before the table may
     * separate it from BKS1. Never search the payload for a marker. */
    for (unsigned i = 0; i < 7 && !image[end - 1]; ++i) --end;
    return end;
}

static DWORD install(BYTE *image, DWORD size, const wchar_t *test)
{
    BYTE digest[32], random[16];
    BCRYPT_ALG_HANDLE alg;
    wchar_t dir[MAX_PATH];
    entry *list = NULL;
    DWORD rc = 7;
    size = overlay_end(image, size);
    if (size < 40 || memcmp(image + size - 4, "BKS1", 4)) return rc;
    DWORD offset = read32(image + size - 8);
    if (!offset || offset >= size - 40 ||
        BCryptOpenAlgorithmProvider(&alg, BCRYPT_SHA256_ALGORITHM, NULL, 0)) return rc;
    BCRYPT_HASH_HANDLE hash = NULL;
    int status = BCryptCreateHash(alg, &hash, NULL, 0, NULL, 0, 0) ||
        BCryptHashData(hash, image + offset, size - 40 - offset, 0) ||
        BCryptFinishHash(hash, digest, sizeof(digest), 0);
    if (hash) BCryptDestroyHash(hash);
    BCryptCloseAlgorithmProvider(alg, 0);
    if (status || memcmp(digest, image + size - 40, 32)) return rc;
    DWORD n = GetTempPathW(MAX_PATH, dir);
    if (!n || n > MAX_PATH - 60 ||
        BCryptGenRandom(NULL, random, sizeof(random), BCRYPT_USE_SYSTEM_PREFERRED_RNG)) return rc;
    wcscpy(dir + n, L"bk-");
    for (unsigned i = 0; i < sizeof(random); ++i)
        swprintf(dir + n + 3 + 2*i, 3, L"%02x", (unsigned)random[i]);
    if (!CreateDirectoryW(dir, NULL)) return rc;
    if (unpack(image + offset, size - 40 - offset, dir, &list))
        rc = run(dir, test);
    /* Reverse creation order, never recurse into untracked paths. */
    while (list) {
        entry *e = list;
        list = e->next;
        if (e->directory) RemoveDirectoryW(e->path);
        else DeleteFileW(e->path);
        free(e);
    }
    RemoveDirectoryW(dir);
    return rc;
}

int WINAPI wWinMain(HINSTANCE instance, HINSTANCE previous, wchar_t *args, int show)
{
    (void)instance; (void)previous; (void)args; (void)show;
    wchar_t path[MAX_PATH];
    int argc;
    wchar_t **argv = CommandLineToArgvW(GetCommandLineW(), &argc);
    DWORD rc = 7, n = GetModuleFileNameW(NULL, path, MAX_PATH);
    if (!argv) return 1;
    if (argc != 1 && (argc != 3 || wcscmp(argv[1], L"--self-test"))) {
        LocalFree(argv);
        return 2;
    }
    if (n && n < MAX_PATH) {
        HANDLE f = CreateFileW(path, GENERIC_READ, FILE_SHARE_READ, NULL,
            OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL, NULL);
        if (f != INVALID_HANDLE_VALUE) {
            LARGE_INTEGER len;
            if (GetFileSizeEx(f, &len) && len.QuadPart > 40 && len.QuadPart < 0x40000000) {
                HANDLE map = CreateFileMappingW(f, NULL, PAGE_READONLY, 0, 0, NULL);
                if (map) {
                    BYTE *image = MapViewOfFile(map, FILE_MAP_READ, 0, 0, 0);
                    if (image) {
                        rc = install(image, len.LowPart, argc == 3 ? argv[2] : NULL);
                        UnmapViewOfFile(image);
                    }
                    CloseHandle(map);
                }
            }
            CloseHandle(f);
        }
    }
    if (argc == 1 && rc == 7)
        MessageBoxW(NULL, L"Cannot extract setup. Check the download and temporary folder.",
            L"BitKeeper Setup", MB_OK | MB_ICONERROR);
    LocalFree(argv);
    return (int)rc;
}
