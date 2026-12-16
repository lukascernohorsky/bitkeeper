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
#ifdef BK_LINKED_LFS
#include "win32/mman.h"
extern int nt_stat(const char *, struct stat *);
extern int bk_test_lfs_stdio(int fd, off_t offset);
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
    rc = 0;
out:
    if (view) UnmapViewOfFile(view);
    if (mapping) CloseHandle(mapping);
    if (fd >= 0) close(fd);
    DeleteFileA(path);
    if (!rc) puts("BK_WINDOWS_LFS_OK");
    return rc;
}
