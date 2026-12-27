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

#ifdef WIN32
#include "windows-runtime-select.h"

static char *
windowsRuntime(int gui)
{
	char *receipt = aprintf("%s/.bk-installed.json", bin);
	char *script = aprintf("%s/installer/runtime-probe.tcl", bin);
	char *found = 0;

	putenv("TCL_LIBRARY=");
	putenv("TK_LIBRARY=");
	putenv("TCLLIBPATH=");
	putenv("TCL_PACKAGE_PATH=");
	putenv("BK_TCLSH=");
	putenv("BK_WISH=");
	if (exists(receipt) && exists(script) && !getenv("BK_PORTABLE")) {
		found = systemRuntime(script, gui);
	}
	free(receipt);
	free(script);
	if (found) return (found);
	found = aprintf("%s/runtime/bin/%s.exe", bin, gui ? "wish" : "tclsh");
	if (executable(found)) return (found);
	free(found);
	return (0);
}
#endif

/* Packaged Windows builds have a private fallback. Keep CLI-only
 * and Unix interpreter overrides for development builds. */
char *
bk_findInterpreter(int gui)
{
	char	*path, *env;

#ifdef WIN32
	path = aprintf("%s/runtime/version.txt", bin);
	if (exists(path)) {
		free(path);
		return (windowsRuntime(gui));
	}
	free(path);
#endif
	env = getenv(gui ? "BK_WISH" : "BK_TCLSH");
	if (env && *env) return (strdup(env));
#ifdef BK_PRIVATE_TCL
	path = aprintf("%s/runtime/bin/bk-%s", bin, gui ? "wish" : "tclsh");
	if (access(path, X_OK) == 0) return (path);
	free(path);
	return (0);
#else
	env = gui ? BK_WISH_DEFAULT : BK_TCLSH_DEFAULT;
	path = which(env);
	/* A configured versioned interpreter is part of the installed
	 * runtime profile. Do not silently switch to another series.
	 * Generic development builds retain the historical search order. */
	if (path || strcmp(env, gui ? "wish" : "tclsh")) return (path);
	unless (path) path = which(gui ? "wish9.1" : "tclsh9.1");
	unless (path) path = which(gui ? "wish9.0" : "tclsh9.0");
	unless (path) path = which(gui ? "wish8.6" : "tclsh8.6");
	return (path);
#endif
}

static int
interpreter_main(char **av, int gui)
{
	char	*cmd, *saved = av[0];
	int	ret;
	pid_t	pid;

	if (gui) putenv("BK_GUI=YES");
	cmd = bk_findInterpreter(gui);
	unless (cmd) {
		fprintf(stderr, "%s\n", gui ?
		    "Cannot find configured Wish interpreter. Please install Tk." :
		    "Cannot find configured Tcl interpreter (Tcl 8.6+ required).");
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

int
tclsh_main(int ac, char **av)
{
	(void)ac;
	return (interpreter_main(av, 0));
}

/* Raw wish invocation: arguments go directly to the configured interpreter,
 * without the named GUI-tool launcher adding a script or argument separator. */
int
wish_main(int ac, char **av)
{
	(void)ac;
	return (interpreter_main(av, 1));
}
