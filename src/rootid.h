#ifndef BK_ROOTID_H
#define BK_ROOTID_H

#include <stddef.h>

enum bk_rootid_status {
    BK_ROOTID_OK = 0,
    BK_ROOTID_UNSUPPORTED = 1,
    BK_ROOTID_ERROR = 2
};

/*
 * Convert the XOR of two non-negative hexadecimal identifiers to the
 * historical lowercase base36 form. Non-hexadecimal historic inputs
 * are outside this helper's contract; a caller may use the old provider.
 * The output is empty on failure when space is available.
 */
enum bk_rootid_status bk_rootid_xor_base36(const char *a, const char *b,
    char *out, size_t outlen);

#endif
