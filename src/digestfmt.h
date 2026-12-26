/* SPDX-License-Identifier: Apache-2.0 */
#ifndef BK_DIGESTFMT_H
#define BK_DIGESTFMT_H
#include <stddef.h>

#define BK_DIGEST_TEXT_SIZE 41
#define BK_BASE64_LINE_INPUT 48
#define BK_BASE64_LINE_SIZE 65
#define BK_BASE64_CLI_LINE_SIZE 4096

/* Format existing MD5 (16 bytes) or SHA-1 (20 bytes) identifiers.
 * The historical BitKeeper alphabet is not standard base64url.
 * Return zero on success, -1 if the arguments do not fit the contract.
 * No hashing, random generation, or authentication takes place here. */
int bk_digest_format(const unsigned char *digest, size_t len, int hex,
    char *out, size_t outlen);

/* Ordinary padded Base64 (not BK64), one CLI line of up to 48 bytes.
 * Returns the number of characters written, excluding the terminating NUL,
 * or -1 on invalid arguments. No newline is written. */
int bk_base64_line(const unsigned char *data, size_t len, char *out,
    size_t outlen);

/* Decode a canonical padded line emitted by bk_base64_line, with no
 * newline. Returns byte count or -1; other historical input belongs to
 * the existing compatibility decoder. Output is unchanged on refusal. */
int bk_base64_decode_line(const char *text, size_t len, unsigned char *out,
    size_t outlen);

/* Decode one ordinary formatted line, allowing ASCII space/tab/CR/VT/FF
 * formatting and a final LF or CRLF, including canonical lines wider than
 * the encoder's width.
 * Ordinary omitted terminal padding is accepted; other noncanonical layouts
 * remain on the compatibility decoder. Returns byte count or -1; output
 * unchanged on refusal. */
int bk_base64_decode_formatted_line(const char *text, size_t len, unsigned char *out,
    size_t outlen);

/* Relaxed historical Base64 for stored fields and the CLI only. */
int bk_base64_legacy(const char *text, size_t len, unsigned char *out,
    size_t capacity);

#endif
