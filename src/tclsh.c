/*
 * Copyright 2005,2015-2016 BitMover, Inc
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

/*
 * tclsh.c - allow running tclsh from within BK
 *
 * This is for running regressions on Tcl without having
 * to launch Wish (which requires a valid display)
 */

#include "system.h"
#include "sccs.h"

#ifndef BK_TCLSH_DEFAULT
#define BK_TCLSH_DEFAULT "tclsh"
#endif
#ifndef BK_WISH_DEFAULT
#define BK_WISH_DEFAULT "wish"
#endif

/* Return an owned interpreter path. The explicit environment override wins. */
char *
bk_findInterpreter(int gui)
{
	char	*path, *env;

	env = getenv(gui ? "BK_WISH" : "BK_TCLSH");
	if (env && *env) return (strdup(env));
#ifdef WIN32
	/* A Windows GUI preview can ship Wish/Tcl alongside the same CLI.
	 * Keep the override and historical system fallback for CLI-only builds. */
	path = aprintf("%s/runtime/bin/%s.exe", bin, gui ? "wish" : "tclsh");
	if (executable(path)) return (path);
	free(path);
#endif
#ifdef BK_PRIVATE_TCL
	path = aprintf("%s/runtime/bin/bk-%s", bin, gui ? "wish" : "tclsh");
	if (access(path, X_OK) == 0) return (path);
	free(path);
	return (0);
#else
	path = which(gui ? BK_WISH_DEFAULT : BK_TCLSH_DEFAULT);
	unless (path) path = which(gui ? "wish" : "tclsh");
	unless (path) path = which(gui ? "wish9.1" : "tclsh9.1");
	unless (path) path = which(gui ? "wish9.0" : "tclsh9.0");
	unless (path) path = which(gui ? "wish8.6" : "tclsh8.6");
	return (path);
#endif
}

int
tclsh_main(int ac, char **av)
{
	char	*cmd, *saved = av[0];
	int	ret;
	pid_t	pid;

	cmd = bk_findInterpreter(0);
	unless (cmd) {
		fprintf(stderr,
		    "Cannot find configured Tcl interpreter (Tcl 8.6+ required).\n");
		return (126);
	}
	av[0] = cmd;
	spawn_tcl = 1;
	pid = spawnvp(_P_NOWAIT, cmd, av);
	spawn_tcl = 0;
	if (pid < 0) fprintf(stderr, "bk: cannot spawn %s\n", cmd);
	av[0] = saved;
	free(cmd);
	if ((pid < 0) || (waitpid(pid, &ret, 0) < 0)) {
		return (126);
	} else if (!WIFEXITED(ret)) {
		return (127);
	} else {
		return (WEXITSTATUS(ret));
	}
}
