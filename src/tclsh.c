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

int
tclsh_main(int ac, char **av)
{
	char	*cmd, *saved = av[0];
	int	ret;
	pid_t	pid;

	cmd = which("tclsh");
	unless (cmd) cmd = which("tclsh8.6");
	unless (cmd) cmd = which("tclsh9.0");
	unless (cmd) {
		fprintf(stderr,
		    "Cannot find system Tcl interpreter. Please install Tcl 8.6+.\n");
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
