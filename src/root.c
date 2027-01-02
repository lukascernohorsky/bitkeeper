/*
 * Copyright 2000,2006,2010-2011,2016 BitMover, Inc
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
 * A GUI tool's default scope is the whole BitKeeper repository. A different
 * Git checkout below that root is not an implicit request to scan the
 * ancestor. Inspect only ancestor marker paths, never the tree contents.
 * Stop at the nearest physical BitKeeper root (not its product), so a
 * valid component or a dual Git/BitKeeper root remains usable.
 */
int
bk_implicit_root_guard(const char *command)
{
	char	cwd[MAXPATH], probe[MAXPATH], marker[MAXPATH];
	char	*root, *end;
	size_t	len;
	int	n;

	unless (getcwd(cwd, sizeof(cwd))) {
		fprintf(stderr, "%s: cannot determine working directory.\n", command);
		return (1);
	}
	unless (root = proj_root(0)) {
		fprintf(stderr, "Cannot find a BitKeeper repository for %s.\n"
		    "root: cannot find package root.\n", cwd);
		return (1);
	}
	len = strlen(root);
	if (!len || !pathneq(cwd, root, len) ||
	    (cwd[len] && (cwd[len] != '/'))) {
		fprintf(stderr, "%s: cannot verify repository %s contains %s.\n",
		    command, root, cwd);
		return (1);
	}
	strcpy(probe, cwd);
	while (strlen(probe) > len) {
		n = snprintf(marker, sizeof(marker), "%s/.git", probe);
		if ((n < 0) || (n >= sizeof(marker))) {
			fprintf(stderr, "%s: cannot inspect checkout boundary for %s.\n",
			    command, cwd);
			return (1);
		}
		/* The marker is either a directory or a worktree file. */
		if (exists(marker)) {
			fprintf(stderr,
			    "Cannot find a BitKeeper repository for %s.\n"
			    "%s refuses to scan ancestor BitKeeper repository %s "
			    "across Git checkout %s.\n"
			    "Use an explicit directory if this ancestor is intended.\n",
			    cwd, command, root, probe);
			return (1);
		}
		end = strrchr(probe, '/');
		if (!end || (end <= probe + len)) break;
		*end = 0;
	}
	return (0);
}

int
root_main(int ac, char **av)
{
	char	*p;
	int	c;
	int	standalone = 0;
	const char *implicit = 0;
	longopt	lopts[] = {
		{ "citool-implicit", 'C' }, /* existing Citool root check */
		{ "gui-implicit", 'G' }, /* internal GUI root check */
		{ "standalone", 'S' },		/* treat comps as standalone */
		{ 0, 0 }
	};

	while ((c = getopt(ac, av, "PRS", lopts)) != -1) {
		switch (c) {
		    case 'C':	implicit = "Citool"; break;
		    case 'G':	implicit = "BitKeeper GUI"; break;
		    case 'P':	break;			// do not doc
		    case 'R':				// do not doc
		    case 'S':	standalone = 1; break;
		    default:	bk_badArg(c, av);
		}
	}
	if (av[optind]) {
		p = isdir(av[optind]) ? av[optind] : dirname(av[optind]);
		if (chdir(p)) {
			perror(p);
			return(1);
		}
	}
	if (implicit && bk_implicit_root_guard(implicit)) return (1);
	bk_nested2root(standalone);
	printf("%s\n", proj_cwd());
	return(0);
}
