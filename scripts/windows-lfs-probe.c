/* SPDX-License-Identifier: Apache-2.0 */
#include <windows.h>
#include <winioctl.h>
#include <sys/types.h>
#include <sys/stat.h>
#include <unistd.h>
#include <fcntl.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <errno.h>
#ifdef BK_LINKED_LFS
#include "win32/mman.h"
#include "mmap.h"
extern int nt_stat(const char *, struct stat *);
extern int bk_test_lfs_stdio(int fd, off_t offset);
extern int bk_mkstemp(char *);
extern char *bk_mkdtemp(char *);
extern char **getdir(char *);
extern void freeLines(char **, void (*)(void *));

/* Exercise the two formerly conflicting archive members in one executable. */
static int test_tempfiles(void)
{
    char dir[] = "bk-temp-regression-XXXXXX";
    char first[MAX_PATH], second[MAX_PATH], value = 0;
    int a = -1, b = -1, rc = 1;
    DWORD flags;
    char **entries = NULL;
    char child[MAX_PATH], longdir[2048];
    int child_created = 0;
    if (!bk_mkdtemp(dir)) return 1;
    snprintf(child, sizeof child, "%s/subdir", dir);
    if (!CreateDirectoryA(child, NULL)) { fprintf(stderr, "Temporary file/directory test failed at line %d (errno=%d, Win32=%lu)\n", __LINE__, errno, (unsigned long)GetLastError()); goto out; }
    child_created = 1;
    snprintf(first, sizeof first, "%s/file-XXXXXX", dir);
    snprintf(second, sizeof second, "%s/file-XXXXXX", dir);
    a = bk_mkstemp(first);
    if (a < 0) { fprintf(stderr, "Temporary file/directory test failed at line %d (errno=%d, Win32=%lu)\n", __LINE__, errno, (unsigned long)GetLastError()); goto out; }
    b = bk_mkstemp(second);
    if (b < 0 || !strcmp(first, second)) { fprintf(stderr, "Temporary file/directory test failed at line %d (errno=%d, Win32=%lu)\n", __LINE__, errno, (unsigned long)GetLastError()); goto out; }
    if (!GetHandleInformation((HANDLE)_get_osfhandle(a), &flags) ||
        (flags & HANDLE_FLAG_INHERIT)) { fprintf(stderr, "Temporary file/directory test failed at line %d (errno=%d, Win32=%lu)\n", __LINE__, errno, (unsigned long)GetLastError()); goto out; }
    if (write(a, "T", 1) != 1 || lseek(a, 0, SEEK_SET) != 0 ||
        read(a, &value, 1) != 1 || value != 'T') { fprintf(stderr, "Temporary file/directory test failed at line %d (errno=%d, Win32=%lu)\n", __LINE__, errno, (unsigned long)GetLastError()); goto out; }
    /* getdir returns a sorted, 1-based lines array with a type byte. */
    entries = getdir(dir);
    /* liblines stores the length in slot zero, not a trailing NULL. */
    uint32_t count = 0;
    if (entries) memcpy(&count, entries, sizeof count);
    if (!entries || (count & UINT32_C(0x07ffffff)) != 3) { fprintf(stderr, "Temporary file/directory test failed at line %d (errno=%d, Win32=%lu)\n", __LINE__, errno, (unsigned long)GetLastError()); goto out; }
    if (!entries[1] || !entries[2] || !entries[3]) { fprintf(stderr, "Temporary file/directory test failed at line %d (errno=%d, Win32=%lu)\n", __LINE__, errno, (unsigned long)GetLastError()); goto out; }
    if (strcmp(entries[1], strrchr(first, '/') + 1) &&
        strcmp(entries[1], strrchr(second, '/') + 1)) { fprintf(stderr, "Temporary file/directory test failed at line %d (errno=%d, Win32=%lu)\n", __LINE__, errno, (unsigned long)GetLastError()); goto out; }
    if (strcmp(entries[2], strrchr(first, '/') + 1) &&
        strcmp(entries[2], strrchr(second, '/') + 1)) { fprintf(stderr, "Temporary file/directory test failed at line %d (errno=%d, Win32=%lu)\n", __LINE__, errno, (unsigned long)GetLastError()); goto out; }
    if (!strcmp(entries[1], entries[2]) || strcmp(entries[3], "subdir")) { fprintf(stderr, "Temporary file/directory test failed at line %d (errno=%d, Win32=%lu)\n", __LINE__, errno, (unsigned long)GetLastError()); goto out; }
    if (entries[1][strlen(entries[1])+1] != 'f' ||
        entries[2][strlen(entries[2])+1] != 'f' ||
        entries[3][strlen(entries[3])+1] != 'd') { fprintf(stderr, "Temporary file/directory test failed at line %d (errno=%d, Win32=%lu)\n", __LINE__, errno, (unsigned long)GetLastError()); goto out; }
    freeLines(entries, free);
    entries = NULL;
    memset(longdir, 'x', sizeof longdir - 1);
    longdir[sizeof longdir - 1] = 0;
    errno = 0;
    entries = getdir(longdir);
    if (entries || errno != ENAMETOOLONG) { fprintf(stderr, "Temporary file/directory test failed at line %d (errno=%d, Win32=%lu)\n", __LINE__, errno, (unsigned long)GetLastError()); goto out; }
    rc = 0;
out:
    if (entries) freeLines(entries, free);
    if (child_created && !RemoveDirectoryA(child)) rc = 1;
    if (b >= 0) { close(b); if (!DeleteFileA(second)) rc = 1; }
    if (a >= 0) { close(a); if (!DeleteFileA(first)) rc = 1; }
    if (!RemoveDirectoryA(dir)) rc = 1;
    if (!rc) {
        puts("BK_WINDOWS_TEMPFILES_OK");
        puts("BK_WINDOWS_GETDIR_OK");
    }
    return rc;
}
#endif

_Static_assert(sizeof(off_t) == 8, "off_t");
_Static_assert(sizeof(((struct stat *)0)->st_size) == 8, "stat size");
#define CHECK(x) do { if (!(x)) { fprintf(stderr, "LFS failure line %d: %s\n", __LINE__, #x); goto out; } } while (0)
int main(void)
{
    const off_t size = INT64_C(5)*1024*1024*1024;
    const off_t offset = INT64_C(4)*1024*1024*1024;
    char path[MAX_PATH], dir[MAX_PATH], value = 0;
    struct stat st;
    DWORD bytes;
    HANDLE h, mapping = NULL;
    void *view = NULL;
    int fd = -1, rc = 1;
    if (!GetTempPathA(MAX_PATH, dir) || !GetTempFileNameA(dir, "bkl", 0, path)) return 1;
    fd = open(path, O_RDWR | O_BINARY);
    CHECK(fd >= 0);
    h = (HANDLE)_get_osfhandle(fd);
    CHECK(DeviceIoControl(h, FSCTL_SET_SPARSE, NULL, 0, NULL, 0, &bytes, NULL));
    CHECK(ftruncate(fd, size) == 0);
    CHECK(stat(path, &st) == 0 && st.st_size == size);
    CHECK(fstat(fd, &st) == 0 && st.st_size == size);
#ifdef BK_LINKED_LFS
    CHECK(test_tempfiles() == 0);
    CHECK(nt_stat(path, &st) == 0 && st.st_size == size);
    {
        int stdio_rc = bk_test_lfs_stdio(fd, offset);
        if (stdio_rc) fprintf(stderr, "BitKeeper private stdio test failed at line %d\n", stdio_rc);
        CHECK(stdio_rc == 0);
    }
    CHECK(mmap(NULL, 4096, PROT_READ, MAP_SHARED, fd, -1) == (char *)-1);
    CHECK(mmap(NULL, 4096, PROT_READ, MAP_SHARED, fd, INT64_MAX) == (char *)-1);
    {
        char *p = mmap(NULL, 4096, PROT_READ | PROT_WRITE, MAP_SHARED, fd, offset);
        CHECK(p != (char *)-1);
        p[0] = 'B';
        msync(p, 4096, MS_SYNC);
        CHECK(munmap(p, 4096) == 0);
        CHECK(lseek(fd, offset, SEEK_SET) == offset);
        CHECK(read(fd, &value, 1) == 1 && value == 'B');
    }
#endif
    CHECK(lseek(fd, offset/2 + 1, SEEK_SET) == offset/2 + 1);
    CHECK(lseek(fd, offset + 1, SEEK_SET) == offset + 1);
    CHECK(write(fd, "X", 1) == 1);
    CHECK(lseek(fd, offset + 1, SEEK_SET) == offset + 1);
    CHECK(read(fd, &value, 1) == 1 && value == 'X');
    mapping = CreateFileMappingA(h, NULL, PAGE_READWRITE, 0, 0, NULL);
    CHECK(mapping != NULL);
    view = MapViewOfFile(mapping, FILE_MAP_WRITE, (DWORD)((uint64_t)offset >> 32), (DWORD)offset, 4096);
    CHECK(view != NULL);
    CHECK(((char *)view)[1] == 'X');
    ((char *)view)[2] = 'Y';
    CHECK(FlushViewOfFile(view, 4096));
    CHECK(UnmapViewOfFile(view)); view = NULL;
    CHECK(CloseHandle(mapping)); mapping = NULL;
    CHECK(lseek(fd, offset + 2, SEEK_SET) == offset + 2);
    CHECK(read(fd, &value, 1) == 1 && value == 'Y');
    CHECK(ftruncate(fd, offset) == 0);
    CHECK(lseek(fd, 0, SEEK_CUR) == offset + 3);
    CHECK(ftruncate(fd, size) == 0);
    CHECK(fstat(fd, &st) == 0 && st.st_size == size);
    CHECK(lseek(fd, -1, SEEK_SET) == -1);
#if defined(BK_LINKED_LFS) && SIZE_MAX < UINT64_MAX
    /* 5 GiB must not be silently mapped as 1 GiB on a 32-bit target. */
    CHECK(close(fd) == 0);
    fd = -1;
    {
        MMAP *whole;
        int saved;
        errno = 0;
        whole = mopen(path, "rb");
        saved = errno;
        if (whole) {
            mclose(whole);
            fprintf(stderr, "mopen accepted a size exceeding SIZE_MAX\n");
            goto out;
        }
        CHECK(saved == EOVERFLOW);
        puts("BK_WINDOWS_MOPEN_OVERFLOW_OK");
    }
#endif
    rc = 0;
out:
    if (view) UnmapViewOfFile(view);
    if (mapping) CloseHandle(mapping);
    if (fd >= 0) close(fd);
    DeleteFileA(path);
    if (!rc) puts("BK_WINDOWS_LFS_OK");
    return rc;
}
