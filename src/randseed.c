/*
 * Copyright 2016 BitMover, Inc
 *
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *     http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */
#include "system.h"
#include "randseed.h"
#include "digestfmt.h"
#ifdef _WIN32
#include <windows.h>
#include <bcrypt.h>
#else
#include <openssl/evp.h>
#include <openssl/rand.h>
#endif

static void mangle(u8 *rand, unsigned int rlen, u8 *buf, int len);

#define	SEEDLEN	16

/* Preserve the 24-byte parent/child record. The system provider seeds its own
 * generator independently of the environment. */
void
rand_setSeed(int setpid)
{
	u32     now = (u32)time(0);
	u32	pid = setpid ? (u32)getpid() : 0;
	u8	buf[8 + SEEDLEN];
	static char out[64]; /* static required for std putenv */

	assert((sizeof(now) + sizeof(pid)) == 8);
	memcpy(buf, &now, 4);
	memcpy(buf + 4, &pid, 4);
	rand_getBytes(buf + 8, SEEDLEN);

	mangle(buf + 8, SEEDLEN, buf, 8);

	strcpy(out, "RANDSEED=");
	if (bk_base64_line(buf, sizeof(buf), out + strlen(out),
	    sizeof(out) - strlen(out)) < 0) {
		fprintf(stderr, "rand_setSeed: encoding failed\n");
		exit(1);
	}
	putenv(out);
}

/*
 * Look for RANDSEED in the environment and validate that it was
 * written by the rand_setSeed() function from my parent process.  If
 * so return 0.
 */
int
rand_checkSeed(void)
{
	char	*p;
	int	i;
	u32	now;
	u32	pid;
	u8	buf[8 + SEEDLEN + 1];

	assert((sizeof(now) + sizeof(pid)) == 8);
	if (!(p = getenv("RANDSEED"))) return (-1);
	i = bk_base64_decode_line(p, strlen(p), buf, sizeof(buf));
	if (i < 0) return (-2);
	if (i != 8 + SEEDLEN) return (-3);
	mangle(buf + 8, SEEDLEN, buf, 8);
	memcpy(&now, buf, 4);
	memcpy(&pid, buf + 4, 4);

#ifndef WIN32
	if (pid && ((u32)getppid() != pid)) return (-4);
#endif

	/*
	 * Must be checked within 30 seconds of when rand_setSeed()
	 * was run.
	 */
	i = time(0) - now;
	if ((i < -5) || (i > 30)) return (-5);

	return (0);
}

/*
 * Fill 'buf' with 'len' random bytes.
 * This random number generator is fast and strong.
 */
void
rand_getBytes(u8 *buf, unsigned int len)
{
	if (!len) return;
#ifdef _WIN32
	if (BCryptGenRandom(NULL, buf, len, BCRYPT_USE_SYSTEM_PREFERRED_RNG) < 0) {
#else
	if (RAND_bytes_ex(NULL, buf, len, 0) != 1) {
#endif
		fprintf(stderr, "randBytes: system random generation failed\n");
		exit(1);
	}
}

static void
mangle(u8 *rand, unsigned int rlen, u8 *buf, int len)
{
#ifdef _WIN32
	BCRYPT_ALG_HANDLE alg = NULL;
	BCRYPT_KEY_HANDLE handle = NULL;
	ULONG written = 0;
	u8 iv[16] = {0};
	int ok;
#else
	EVP_CIPHER_CTX *ctx;
	int n = 0, tail = 0, ok;
#endif
	u8 sym_IV[16], result[32];
	unsigned int i;
	u8	skey[32];
	const u8 key[] = {
		0x93, 0xa3, 0xab, 0x0a, 0x8c, 0x88, 0xfb, 0x2d,
		0x50, 0x42, 0x15, 0xe5, 0x38, 0x9f, 0x4d, 0x02
	};

	memset(sym_IV, 0, sizeof(sym_IV));
	assert(rlen + sizeof(key) == sizeof(skey));
	for (i = 0; i < rlen; i++) skey[i] = rand[i];
	for (; i < sizeof(skey); i++) skey[i] = key[i - rlen];

	/* The record uses just eight bytes of the first zero-counter block.
	 * No counter increment occurs, so legacy byte order is immaterial. */
#ifdef _WIN32
	/* CBC with zero IV on a single zero block yields AES(key, 0). */
	ok = len == 8 &&
	    BCryptOpenAlgorithmProvider(&alg, BCRYPT_AES_ALGORITHM, NULL, 0) >= 0 &&
	    BCryptSetProperty(alg, BCRYPT_CHAINING_MODE, (PUCHAR)BCRYPT_CHAIN_MODE_CBC,
	        sizeof(BCRYPT_CHAIN_MODE_CBC), 0) >= 0 &&
	    BCryptGenerateSymmetricKey(alg, &handle, NULL, 0, skey, sizeof(skey), 0) >= 0 &&
	    BCryptEncrypt(handle, sym_IV, sizeof(sym_IV), NULL, iv, sizeof(iv),
	        result, sizeof(result), &written, 0) >= 0 && written == 16;
	if (handle) BCryptDestroyKey(handle);
	if (alg) BCryptCloseAlgorithmProvider(alg, 0);
	SecureZeroMemory(skey, sizeof(skey));
	if (ok) for (i = 0; i < 8; ++i) result[i] ^= buf[i];
#else
	ctx = EVP_CIPHER_CTX_new();
	ok = ctx && len == 8 &&
	    EVP_EncryptInit_ex(ctx, EVP_aes_256_ctr(), NULL, skey, sym_IV) == 1 &&
	    EVP_EncryptUpdate(ctx, result, &n, buf, len) == 1 && n == len &&
	    EVP_EncryptFinal_ex(ctx, result + n, &tail) == 1 && tail == 0;
	EVP_CIPHER_CTX_free(ctx);
	OPENSSL_cleanse(skey, sizeof(skey));
#endif
	if (!ok) {
		fprintf(stderr, "randseed: record conversion failed\n");
		exit(1);
	}
	memcpy(buf, result, len);
#ifdef _WIN32
	SecureZeroMemory(result, sizeof(result));
#else
	OPENSSL_cleanse(result, sizeof(result));
#endif
}
