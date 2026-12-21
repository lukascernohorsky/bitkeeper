/* SPDX-License-Identifier: Apache-2.0
 * Shared Windows runtime selector. Also compiled by the native CI test.
 * The including translation unit supplies aprintf() and the Win32 API.
 */
#ifndef BK_WINDOWS_RUNTIME_SELECT_H
#define BK_WINDOWS_RUNTIME_SELECT_H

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

/* Only accept local, absolute paths; never consult the process PATH. */
static char *
runtimePairSuffix(char *dir, char *script, int gui, const char *suffix)
{
	char *tcl = aprintf("%s\\tclsh%s.exe", dir, suffix);
	char *wish = aprintf("%s\\wish%s.exe", dir, suffix);
	DWORD code;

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
	return (0);
}

/* Versioned distributions may use names such as tclsh86t or tclsh9.2.
 * Accept numeric suffixes only; the probe verifies the actual version. */
static int
runtimeVersionSuffix(char *suffix)
{
	int digits = 0, dot = 0;

	for (; *suffix; ++suffix) {
		if (*suffix >= '0' && *suffix <= '9') {
			++digits;
		} else if (*suffix == '.' && digits && !dot) {
			dot = 1;
			digits = 0;
		} else if ((*suffix == 't' || *suffix == 'T') && digits &&
		    !suffix[1]) {
			return (1);
		} else {
			return (0);
		}
	}
	return (digits != 0);
}

static char *
runtimePair(char *dir, char *script, int gui)
{
	static const char *suffixes[] = {
		"", "91", "90", "86", "86t", "9.1", "9.0", "8.6", 0
	};
	char drive[] = "C:\\";
	char *pattern, *found = 0, *ext;
	int i;
	WIN32_FIND_DATAA data;
	HANDLE search;

	if (!isalpha((unsigned char)dir[0]) || (dir[1] != ':') ||
	    (dir[2] != '\\') || strpbrk(dir, "\"%;") ||
	    strstr(dir, "..")) return (0);
	drive[0] = dir[0];
	if (GetDriveTypeA(drive) != DRIVE_FIXED) return (0);
	for (i = 0; suffixes[i]; ++i) {
		if ((found = runtimePairSuffix(dir, script, gui, suffixes[i])))
			return (found);
	}
	pattern = aprintf("%s\\tclsh*.exe", dir);
	search = FindFirstFileA(pattern, &data);
	free(pattern);
	if (search == INVALID_HANDLE_VALUE) return (0);
	do {
		if (data.dwFileAttributes & FILE_ATTRIBUTE_DIRECTORY) continue;
		ext = strrchr(data.cFileName, '.');
		if (!ext || _stricmp(ext, ".exe") ||
		    (ext <= data.cFileName + 5)) continue;
		*ext = 0;
		for (i = 0; suffixes[i]; ++i) {
			if (!_stricmp(suffixes[i], data.cFileName + 5)) break;
		}
		if (suffixes[i]) continue;
		if (runtimeVersionSuffix(data.cFileName + 5) &&
		    (found = runtimePairSuffix(dir, script, gui, data.cFileName + 5)))
			break;
	} while (FindNextFileA(search, &data));
	FindClose(search);
	return (found);
}

/* Expand one registry entry at a time, never an entire PATH. In
 * particular, an expansion to a list of paths is not a trusted directory. */
static char *
runtimePath(char *paths, char *script, int gui)
{
	char *dir, *next, *end, *found, expanded[32768];
	DWORD n;

	for (dir = paths; dir; dir = next) {
		next = strchr(dir, ';');
		if (next) *next++ = 0;
		while (*dir == ' ' || *dir == '\t') ++dir;
		end = dir + strlen(dir);
		while (end > dir && (end[-1] == ' ' || end[-1] == '\t')) --end;
		*end = 0;
		if (end - dir >= 2 && *dir == '"' && end[-1] == '"') {
			++dir;
			*--end = 0;
		}
		if (!*dir) continue;
		n = ExpandEnvironmentStringsA(dir, expanded, sizeof(expanded));
		if (!n || n > sizeof(expanded)) continue;
		if ((found = runtimePair(expanded, script, gui))) return (found);
	}
	return (0);
}

static char *
runtimeRegistryPath(HKEY hive, const char *key, char *script, int gui)
{
	char dirs[32768];
	DWORD size = sizeof(dirs);

	if (RegGetValueA(hive, key, "Path",
	    RRF_RT_REG_SZ|RRF_RT_REG_EXPAND_SZ|RRF_NOEXPAND,
	    0, dirs, &size)) return (0);
	return (runtimePath(dirs, script, gui));
}

/* Elevated processes never run a discovered third-party interpreter.
 * Normal installations prefer machine PATH, then per-user PATH. */
static char *
systemRuntime(char *script, int gui)
{
	char dirs[32768], *dir, *found;
	DWORD size = sizeof(dirs), n;
	HANDLE token;
	TOKEN_ELEVATION elevation;

	if (!OpenProcessToken(GetCurrentProcess(), TOKEN_QUERY, &token)) return (0);
	if (!GetTokenInformation(token, TokenElevation, &elevation,
	    sizeof(elevation), &n)) elevation.TokenIsElevated = 1;
	CloseHandle(token);
	if (elevation.TokenIsElevated) return (0);
	found = runtimeRegistryPath(HKEY_LOCAL_MACHINE,
	    "SYSTEM\\CurrentControlSet\\Control\\Session Manager\\Environment",
	    script, gui);
	if (!found) found = runtimeRegistryPath(HKEY_CURRENT_USER,
	    "Environment", script, gui);
	if (found) return (found);
	if (!RegGetValueA(HKEY_LOCAL_MACHINE,
	    "SOFTWARE\\Microsoft\\Windows\\CurrentVersion", "ProgramFilesDir",
	    RRF_RT_REG_SZ, 0, dirs, &size)) {
		dir = aprintf("%s\\Tcl\\bin", dirs);
		found = runtimePair(dir, script, gui);
		free(dir);
	}
	return (found);
}
#endif
