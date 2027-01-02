/*
 * Copyright 2001-2002,2005-2006,2015-2016 BitMover, Inc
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
#include "sccs.h"

/*
 * sccs.c - provide semi compatible interfaces to the sccs front end command.
 *
 * create - Create (initialize) history files.  Same as bk new && bk get.
 * deledit - same as a delta -L
 * delget - same as delta -u
 * val - alias for admin -hhhh
 *
 * Some aliases:
 * enter - same as bk new (done in bk.c)
 * sccsdiff - alias for diffs (done in bk.c)
 */
int
create_main(int ac, char **av)
{
	av[0] = "add";
	if (delta_main(ac, av)) return (1);
	av[0] = "get";
	if (get_main(ac, av)) return (1);
	return (0);
}

/* The compatibility commands borrow the input strings but own their new
 * argument vectors. A delegated command can return or use bk_exit() to
 * reach main's cleanup directly. Keep each active vector owned in both
 * cases, without bounding the caller's argument count artificially. */
private struct compat_argv {
	struct compat_argv *next;
	char	**av;
} *compat_args;

private void
compat_pop(void)
{
	struct compat_argv *owned = compat_args;

	assert(owned);
	compat_args = owned->next;
	free(owned->av);
	free(owned);
}

void
sccs_compat_cleanup(void)
{
	while (compat_args) compat_pop();
}

private int
compat_call(int ac, char **av, int (*command)(int, char **),
    char *name, char *flag, char *additional)
{
	struct compat_argv *owned;
	int	prefix = additional ? 3 : 2;
	int	rc;
	char	**nav;

	unless (owned = malloc(sizeof(*owned))) goto nomem;
	unless (nav = calloc((size_t)ac + prefix, sizeof(*nav))) {
		free(owned);
		goto nomem;
	}
	owned->av = nav;
	owned->next = compat_args;
	compat_args = owned;
	nav[0] = name;
	nav[1] = flag;
	if (additional) nav[2] = additional;
	/* Also copy the terminating NULL; the strings belong to the caller. */
	memcpy(nav + prefix, av + 1, (size_t)ac * sizeof(*nav));
	rc = command(ac + prefix - 1, nav);
	compat_pop();
	return (rc);
nomem:
	fprintf(stderr, "%s: cannot allocate arguments\n", av[0]);
	return (1);
}

int
deledit_main(int ac, char **av)
{
	return (compat_call(ac, av, delta_main, "delta", "-lf", "-Y"));
}

int
delget_main(int ac, char **av)
{
	return (compat_call(ac, av, delta_main, "delta", "-uf", "-Y"));
}

int
val_main(int ac, char **av)
{
	return (compat_call(ac, av, admin_main, "admin", "-hhh", 0));
}
