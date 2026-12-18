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
/* Run a known script with an absolute executable and no command shell.
 * A broken Wish can display a startup dialog, so bound the wait. */
static DWORD
runtimeProbe(char *exe, char *script, char *dir)
{
	STARTUPINFOA si = {0};
	PROCESS_INFORMATION pi;
	DWORD code = 0;
	char *cmd = aprintf("\"%s\" \"%s\" %d", exe, script, (int)sizeof(void *));

	si.cb = sizeof(si);
	si.dwFlags = STARTF_USESHOWWINDOW;
	si.wShowWindow = SW_HIDE;
	if (CreateProcessA(exe, cmd, 0, 0, FALSE, CREATE_NO_WINDOW,
	    0, dir, &si, &pi)) {
		CloseHandle(pi.hThread);
		if (WaitForSingleObject(pi.hProcess, 4000) == WAIT_OBJECT_0) {
			GetExitCodeProcess(pi.hProcess, &code);
		} else {
			TerminateProcess(pi.hProcess, 1);
		}
		CloseHandle(pi.hProcess);
	}
	free(cmd);
	return (code);
}

/* Check the PE machine before starting either half of the pair. */
static int
runtimeMachine(char *path)
{
	HANDLE h;
	IMAGE_DOS_HEADER dos;
	DWORD n, sig;
	IMAGE_FILE_HEADER hdr;
#if defined(__aarch64__) || defined(_M_ARM64)
	const WORD machine = IMAGE_FILE_MACHINE_ARM64;
#elif defined(_WIN64)
	const WORD machine = IMAGE_FILE_MACHINE_AMD64;
#else
	const WORD machine = IMAGE_FILE_MACHINE_I386;
#endif
	int ok;

	h = CreateFileA(path, GENERIC_READ, FILE_SHARE_READ, 0,
	    OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL, 0);
	if (h == INVALID_HANDLE_VALUE) return (0);
	ok = ReadFile(h, &dos, sizeof(dos), &n, 0) && (n == sizeof(dos)) &&
	    (dos.e_magic == IMAGE_DOS_SIGNATURE) && (dos.e_lfanew > 0) &&
	    (SetFilePointer(h, dos.e_lfanew, 0, FILE_BEGIN) != INVALID_SET_FILE_POINTER) &&
	    ReadFile(h, &sig, sizeof(sig), &n, 0) && (n == sizeof(sig)) &&
	    (sig == IMAGE_NT_SIGNATURE) &&
	    ReadFile(h, &hdr, sizeof(hdr), &n, 0) && (n == sizeof(hdr)) &&
	    (hdr.Machine == machine);
	CloseHandle(h);
	return (ok);
}

static char *
runtimePair(char *dir, char *script, int gui)
{
	static const char *suffix[] = {"", "91", "90", "86", "9.1", "9.0", "8.6", 0};
	char *tcl, *wish;
	char drive[] = "C:\\";
	DWORD code;
	int i;

	if (!isalpha((unsigned char)dir[0]) || (dir[1] != ':') ||
	    (dir[2] != '\\') || strpbrk(dir, "\"%") || strstr(dir, "..")) return (0);
	drive[0] = dir[0];
	if (GetDriveTypeA(drive) != DRIVE_FIXED) return (0);
	for (i = 0; suffix[i]; ++i) {
		tcl = aprintf("%s\\tclsh%s.exe", dir, suffix[i]);
		wish = aprintf("%s\\wish%s.exe", dir, suffix[i]);
		if (runtimeMachine(tcl) && runtimeMachine(wish)) {
			code = runtimeProbe(tcl, script, dir);
			if ((code >= 10806) && (code < 20000) &&
			    (runtimeProbe(wish, script, dir) == code)) {
				free(gui ? tcl : wish);
				return (gui ? wish : tcl);
			}
		}
		free(tcl);
		free(wish);
	}
	return (0);
}

/* Read machine configuration directly. Never search the repository,
 * the user's PATH or the directory from which bk was invoked. */
static char *
systemRuntime(char *script, int gui)
{
	char dirs[32768], *dir, *next, *found = 0;
	DWORD size = sizeof(dirs), n;
	HANDLE token;
	TOKEN_ELEVATION elevation;

	if (!OpenProcessToken(GetCurrentProcess(), TOKEN_QUERY, &token)) return (0);
	if (!GetTokenInformation(token, TokenElevation, &elevation,
	    sizeof(elevation), &n)) elevation.TokenIsElevated = 1;
	CloseHandle(token);
	if (elevation.TokenIsElevated) return (0);
	if (!RegGetValueA(HKEY_LOCAL_MACHINE,
	    "SYSTEM\\CurrentControlSet\\Control\\Session Manager\\Environment",
	    "Path", RRF_RT_REG_SZ|RRF_RT_REG_EXPAND_SZ|RRF_NOEXPAND,
	    0, dirs, &size)) {
		for (dir = dirs; dir; dir = next) {
			next = strchr(dir, ';');
			if (next) *next++ = 0;
			if ((found = runtimePair(dir, script, gui))) return (found);
		}
	}
	size = sizeof(dirs);
	if (!RegGetValueA(HKEY_LOCAL_MACHINE,
	    "SOFTWARE\\Microsoft\\Windows\\CurrentVersion", "ProgramFilesDir",
	    RRF_RT_REG_SZ, 0, dirs, &size)) {
		dir = aprintf("%s\\Tcl\\bin", dirs);
		found = runtimePair(dir, script, gui);
		free(dir);
	}
	return (found);
}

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
