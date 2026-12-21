/* SPDX-License-Identifier: Apache-2.0
 * Read-only Win32 primitives for the Tcl installer. Enumerate hidden files
 * too, reject all reparse tags before descent, and hash via Windows CNG.
 * Emit UTF-8 records through the pipe supplied by Tcl, even without a console.
 */
#include <bcrypt.h>
#include <stdlib.h>

static BCRYPT_ALG_HANDLE algorithm;
static wchar_t scanpath[CAP];
static char record[4 * CAP + 80];
static unsigned char block[65536];

static int digest_file(char *out)
{
    static const char hex[] = "0123456789abcdef";
    HANDLE f = CreateFileW(scanpath, GENERIC_READ, FILE_SHARE_READ, NULL,
        OPEN_EXISTING, FILE_FLAG_OPEN_REPARSE_POINT | FILE_FLAG_SEQUENTIAL_SCAN, NULL);
    BCRYPT_HASH_HANDLE hash = NULL;
    BY_HANDLE_FILE_INFORMATION info;
    DWORD count;
    unsigned char digest[32];
    int ok = 0;
    if (f == INVALID_HANDLE_VALUE) return 0;
    if (!GetFileInformationByHandle(f, &info) ||
        (info.dwFileAttributes & FILE_ATTRIBUTE_REPARSE_POINT) ||
        BCryptCreateHash(algorithm, &hash, NULL, 0, NULL, 0, 0)) goto done;
    for (;;) {
        if (!ReadFile(f, block, sizeof(block), &count, NULL)) goto done;
        if (!count) break;
        if (BCryptHashData(hash, block, count, 0)) goto done;
    }
    if (BCryptFinishHash(hash, digest, sizeof(digest), 0)) goto done;
    for (size_t i = 0; i < sizeof(digest); ++i) {
        out[i*2] = hex[digest[i] >> 4];
        out[i*2+1] = hex[digest[i] & 15];
    }
    ok = 1;
done:
    if (hash) BCryptDestroyHash(hash);
    CloseHandle(f);
    return ok;
}

static int emit_row(const wchar_t *relative, int dir)
{
    int offset = dir ? 2 : 67;
    DWORD written;
    record[0] = dir ? 'D' : 'F';
    record[1] = record[offset-1] = '\t';
    if (!dir && !digest_file(record + 2)) return 0;
    int n = WideCharToMultiByte(CP_UTF8, WC_ERR_INVALID_CHARS, relative, -1,
        record + offset, (int)sizeof(record) - offset, NULL, NULL);
    if (!n) return 0;
    for (int i = offset; i < offset+n-1; ++i) {
        if ((unsigned char)record[i] < 32 || record[i] == 127) return 0;
        if (record[i] == '\\') record[i] = '/';
    }
    DWORD size = (DWORD)(offset + n);
    record[size-1] = '\n';
    return WriteFile(GetStdHandle(STD_OUTPUT_HANDLE), record, size, &written, NULL)
        && written == size;
}

/* Return 2 for a reparse point, 1 for an incomplete scan. */
static int walk_dir(size_t base, size_t pos, unsigned depth)
{
    WIN32_FIND_DATAW entry;
    if (depth > 128 || pos + 3 > CAP) return 1;
    if (scanpath[pos-1] != L'\\') scanpath[pos++] = L'\\';
    wcscpy(scanpath + pos, L"*");
    HANDLE search = FindFirstFileW(scanpath, &entry);
    if (search == INVALID_HANDLE_VALUE) return GetLastError() == ERROR_FILE_NOT_FOUND ? 0 : 1;
    int rc = 0;
    do {
        const wchar_t *name = entry.cFileName;
        if (!wcscmp(name, L".") || !wcscmp(name, L"..")) continue;
        if (entry.dwFileAttributes & FILE_ATTRIBUTE_REPARSE_POINT) { rc = 2; break; }
        size_t len = wcslen(name);
        if (!len || len + pos >= CAP || name[len-1] == L'.' || name[len-1] == L' ') {
            rc = 1;
            break;
        }
        wcscpy(scanpath + pos, name);
        int dir = !!(entry.dwFileAttributes & FILE_ATTRIBUTE_DIRECTORY);
        if (!emit_row(scanpath + base, dir)) { rc = 1; break; }
        if (dir && (rc = walk_dir(base, pos + len, depth + 1))) break;
    } while (FindNextFileW(search, &entry));
    if (!rc && GetLastError() != ERROR_NO_MORE_FILES) rc = 1;
    FindClose(search);
    return rc;
}

static int inventory(const wchar_t *dir, int check_only)
{
    DWORD n = GetFullPathNameW(dir, CAP, scanpath, NULL);
    if (n < 3 || n >= CAP || scanpath[1] != L':' || scanpath[2] != L'\\') return 1;
    while (n > 3 && scanpath[n-1] == L'\\') scanpath[--n] = 0;
    for (DWORD i = 3; i <= n; ++i) {
        if (i < n && scanpath[i] != L'\\') continue;
        wchar_t saved = scanpath[i];
        scanpath[i] = 0;
        DWORD attr = GetFileAttributesW(scanpath);
        scanpath[i] = saved;
        if (attr == INVALID_FILE_ATTRIBUTES || !(attr & FILE_ATTRIBUTE_DIRECTORY)) return 1;
        if (attr & FILE_ATTRIBUTE_REPARSE_POINT) return 2;
    }
    if (check_only) return 0;
    if (BCryptOpenAlgorithmProvider(&algorithm, BCRYPT_SHA256_ALGORITHM, NULL, 0)) return 1;
    int result = walk_dir(n == 3 ? n : n + 1, n, 0);
    BCryptCloseAlgorithmProvider(algorithm, 0);
    return result;
}
