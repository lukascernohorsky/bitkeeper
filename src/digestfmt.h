/* SPDX-License-Identifier: Apache-2.0 */
#ifndef BK_DIGESTFMT_H
#define BK_DIGESTFMT_H
#include <stddef.h>

#define BK_DIGEST_TEXT_SIZE 41

/* Format existing MD5 (16 bytes) or SHA-1 (20 bytes) identifiers.
 * The historical BitKeeper alphabet is not standard base64url.
 * Return zero on success, -1 if the arguments do not fit the contract.
 * No hashing, random generation, or authentication takes place here. */
int bk_digest_format(const unsigned char *digest, size_t len, int hex,
    char *out, size_t outlen);

#endif
