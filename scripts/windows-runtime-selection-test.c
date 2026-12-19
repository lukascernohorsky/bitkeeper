/* SPDX-License-Identifier: Apache-2.0
 * CI-only native harness for the exact selector used by bk.
 */
#ifndef _WIN32_WINNT
#define _WIN32_WINNT 0x0601
#endif
#include <windows.h>
#include <ctype.h>
#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static char *
aprintf(const char *fmt, ...)
{
	va_list ap;
	int n;
	char *result;

	va_start(ap, fmt);
	n = vsnprintf(NULL, 0, fmt, ap);
	va_end(ap);
	if (n < 0 || !(result = malloc((size_t)n + 1))) exit(2);
	va_start(ap, fmt);
	vsnprintf(result, (size_t)n + 1, fmt, ap);
	va_end(ap);
	return (result);
}

#include "../src/windows-runtime-select.h"

int
main(int argc, char **argv)
{
	char *found;
	int gui, ok = 1;

	/* When copied as a broken candidate, mimic an executable which
	 * ignores the probe and returns success without running Tcl. */
	if (argc == 3) return (0);
	if (argc != 5) return (2);
	SetEnvironmentVariableA("TCL_LIBRARY", NULL);
	SetEnvironmentVariableA("TK_LIBRARY", NULL);
	SetEnvironmentVariableA("TCLLIBPATH", NULL);
	SetEnvironmentVariableA("TCL_PACKAGE_PATH", NULL);
	for (gui = 0; gui < 2; ++gui) {
		const char *expected = argv[3 + gui];
		if (!strcmp(argv[1], "--actual")) {
			found = systemRuntime(argv[2], gui);
		} else {
			found = runtimeRegistryPath(HKEY_CURRENT_USER, argv[1],
			    argv[2], gui);
		}
		if ((!found && strcmp(expected, "-")) ||
		    (found && _stricmp(found, expected))) {
			fprintf(stderr, "%s selector: expected %s, got %s\n",
			    gui ? "wish" : "tclsh", expected, found ? found : "-");
			ok = 0;
		}
		free(found);
	}
	return (ok ? 0 : 1);
}
