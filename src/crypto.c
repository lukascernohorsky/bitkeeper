/*
 * Copyright 2002-2008,2010-2011,2015-2016 BitMover, Inc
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

#include "sccs.h"
#include "randseed.h"
#include "digestfmt.h"
#include "legacy_digest.h"

private	int	use_sha1_hash = 0;
private	int	hex_output = 0;

/*
 * -h <data>
 *    # hash data or read stdin for "-"
 *
 * -S
 *    # use sha1 instead of md5 for -h
 * -X
 *    # print hash results in hex instead of base64 for -h
 */

int
crypto_main(int ac, char **av)
{
	int	c;
	int	mode = 0;
	int	args, optargs;
	int	ret = 1;
	char	text[BK_DIGEST_TEXT_SIZE];
	enum bk_legacy_digest_kind kind;

	while ((c = getopt(ac, av, "hSX", 0)) != -1) {
		switch (c) {
		    case 'h':
			if (mode) usage();
			mode = c;
			break;
		    case 'S': use_sha1_hash = 1; break;
		    case 'X': hex_output = 1; break;
		    default: bk_badArg(c, av);
		}
	}
	optargs = 0;
	switch (mode) {
	    default: args = 1; break;
	    case 'h': args = 1; optargs = 0; break;
	}
	if (ac - optind < args || ac - optind > args + optargs) {
		fprintf(stderr, "ERROR: wrong number of args!\n");
		usage();
	}

	setmode(0, _O_BINARY);

	switch (mode) {
	    case 'h':
		kind = use_sha1_hash ? BK_LEGACY_CONTENT_SHA1 : BK_LEGACY_CONTENT_MD5;
		if (streq(av[optind], "-")) {
			ret = bk_legacy_content_digest_fd(kind, 0, hex_output,
			    text, sizeof(text));
		} else {
			ret = bk_legacy_content_digest_bytes(kind, av[optind],
			    strlen(av[optind]), hex_output, text, sizeof(text));
		}
		if (ret) {
			fprintf(stderr, "crypto: content digest unavailable or failed\n");
			return (1);
		}
		puts(text);
		ret = 0;
		break;
	    default:
		usage();
	}
	return (ret);
}

int
base64_main(int ac, char **av)
{
	int	c;
	int	unpack = 0;
	long	len, outlen;
	char	buf[BK_BASE64_CLI_LINE_SIZE], out[BK_BASE64_CLI_LINE_SIZE];

	while ((c = getopt(ac, av, "d", 0)) != -1) {
		switch (c) {
		    case 'd': unpack = 1; break;
		    default: bk_badArg(c, av);
		}
	}

	if (unpack) {
		setmode(fileno(stdout), _O_BINARY);
		while (fgets(buf, sizeof(buf), stdin)) {
			len = strlen(buf);
			outlen = bk_base64_decode_formatted_line(buf, len,
			    (unsigned char *)out, sizeof(out));
			if (outlen >= 0) {
				fwrite(out, 1, outlen, stdout);
				continue;
			}
			outlen = bk_base64_legacy(buf, len,
			    (unsigned char *)out, sizeof(out));
			if (outlen < 0) {
				fprintf(stderr, "base64: invalid input\n");
				return (1);
			}
			fwrite(out, 1, outlen, stdout);
		}
	} else {
		setmode(fileno(stdin), _O_BINARY);
		while (len = fread(buf, 1, BK_BASE64_LINE_INPUT, stdin)) {
			outlen = bk_base64_line((const unsigned char *)buf,
			    len, out, sizeof(out));
			if (outlen < 0) {
				fprintf(stderr, "base64: cannot encode line\n");
				return (1);
			}
			fwrite(out, 1, outlen, stdout);
			putchar('\n');
		}
	}
	return (0);
}

char *
hashstr(char *str, int len)
{
	char text[BK_DIGEST_TEXT_SIZE];
	enum bk_legacy_digest_kind kind = use_sha1_hash ?
	    BK_LEGACY_CONTENT_SHA1 : BK_LEGACY_CONTENT_MD5;
	int rc;

	if (!str || len < 0) return (0);
	if (len == 1 && str[0] == '-') {
		rc = bk_legacy_content_digest_fd(kind, 0, hex_output,
		    text, sizeof(text));
	} else {
		rc = bk_legacy_content_digest_bytes(kind, str, len, hex_output,
		    text, sizeof(text));
	}
	return (rc ? 0 : strdup(text));
}

char *
hashstream(int fd)
{
	char text[BK_DIGEST_TEXT_SIZE];

	if (bk_legacy_content_digest_fd(BK_LEGACY_CONTENT_MD5, fd, 0,
	    text, sizeof(text))) return (0);
	return (strdup(text));
}

/*
 * only setup the special key in the environment for restricted commands
 */
void
bk_preSpawnHook(int flags, char *av[])
{
	if (spawn_tcl || streq(av[0], "bk")) {
		/* bk calling itself */
		rand_setSeed((flags & _P_DETACH) ? 0 : 1);
	} else {
		/*
		 * calling other commands, need to clear since win32
		 * can't validate the ppid pointer.
		 */
		putenv("RANDSEED=");
	}

	/*
	 * Flush anything cached in proj structs before running
	 * another process.
	 */
	proj_flush(0);
}

/*
 * A little helper funtion to find hash conflicts for BAM tests
 * Ex: These 3 files are conflicts: 155 236 317
 */
int
findhashdup_main(int ac, char **av)
{
	hash	*h;
	int	cnt = 0, max;
	u32	i, len, a32;
	char	buf[64];

	if (!av[1] || av[2]) return (1);
	max = atoi(av[1]);
	h = hash_new(HASH_MEMHASH);

	for (i = 0; ; i++) {
		len = sprintf(buf, "%d\n", i);
		a32 = adler32(0, (const Bytef *)buf, len);

		unless (hash_insert(h, &a32, 4, buf, len)) {
			printf("dup %.*s && %.*s == %08x\n",
			    len-1, buf, h->vlen-1, (char *)h->vptr,
			    *(u32 *)h->kptr);
			if (++cnt >= max) return (0);
		}
	}
	return (0);
}

/*
 * given a filename return
 * HASH/base
 */
char *
file_fanout(char *base)
{
	char	text[BK_DIGEST_TEXT_SIZE];

	/* make sure it really is a basename */
	assert(!strchr(base, '/'));

	/* Historical storage directory prefix, not an authentication hash. */
	if (bk_legacy_content_digest_bytes(BK_LEGACY_CONTENT_MD5, base,
	    strlen(base), 1, text, sizeof(text))) {
		fprintf(stderr, "file_fanout: content digest unavailable\n");
		exit(1);
	}
	return (aprintf("%.2s/%s", text, base));
}
