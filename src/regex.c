/*
 * Copyright 2004,2010,2014-2016 BitMover, Inc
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

#define PCRE2_CODE_UNIT_WIDTH 8
#include <pcre2.h>
#include "system.h"
#include "sccs.h"

pcre2_code *
regex_compile(const char *pattern, uint32_t options, int *error,
    PCRE2_SIZE *offset)
{
	pcre2_code *re;

	re = pcre2_compile((PCRE2_SPTR)pattern, PCRE2_ZERO_TERMINATED,
	    options, error, offset, 0);
#if defined(PCRE2_EXTRA_ALLOW_LOOKAROUND_BSK) && defined(PCRE2_ERROR_BACKSLASH_K_IN_LOOKAROUND)
	/* Preserve PCRE1's support for \K in a lookaround. */
	if (!re && (*error == PCRE2_ERROR_BACKSLASH_K_IN_LOOKAROUND)) {
		pcre2_compile_context *ctx = pcre2_compile_context_create(0);

		unless (ctx) {
			*error = PCRE2_ERROR_HEAP_FAILED;
			return (0);
		}
		pcre2_set_compile_extra_options(ctx,
		    PCRE2_EXTRA_ALLOW_LOOKAROUND_BSK);
		re = pcre2_compile((PCRE2_SPTR)pattern, PCRE2_ZERO_TERMINATED,
		    options, error, offset, ctx);
		pcre2_compile_context_free(ctx);
	}
#endif
	return (re);
}

int
regex_main(int ac, char **av)
{
	pcre2_code      *re;
	pcre2_match_data *match_data;
	int             i, errcode, match;
	PCRE2_SIZE      off;
	char            errbuffer[256];
	int             matched = 0;

	unless (av[1] && av[2]) usage();
	re = regex_compile(av[1], 0, &errcode, &off);
	unless (re) {
		pcre2_get_error_message_8(errcode, (PCRE2_UCHAR *)errbuffer, sizeof(errbuffer));
		fprintf(stderr, "pcre2_compile returned error: %s\n", errbuffer);
		return(1);
	}
	match_data = pcre2_match_data_create_from_pattern_8(re, 0);
	unless (match_data) {
		pcre2_code_free(re);
		fprintf(stderr, "regex: cannot allocate match data\n");
		return (1);
	}
	for (i = 2; av[i]; i++) {
		match = pcre2_match(re, (PCRE2_SPTR)av[i], strlen(av[i]),
		    0, 0, match_data, 0);
		if ((match < 0) && (match != PCRE2_ERROR_NOMATCH)) {
			pcre2_get_error_message(match, (PCRE2_UCHAR *)errbuffer,
			    sizeof(errbuffer));
			fprintf(stderr, "regex: %s\n", errbuffer);
			matched = -1;
			break;
		}
		if (match >= 0) {
			printf("%s matches.\n", av[i]);
			matched = 1;
		}
	}
	unless (matched) printf("No match.\n");
	pcre2_match_data_free_8(match_data);
	pcre2_code_free_8(re);
	return (matched < 0 ? 2 : !matched);
}
