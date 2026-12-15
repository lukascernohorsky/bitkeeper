/*
 * Copyright 2005-2006,2015-2016 BitMover, Inc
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

#include <winsock2.h>
#include <windows.h>
#include <stdint.h>
#include <stdio.h>
#include <io.h>
#include <fcntl.h>
#include <sys/stat.h>
#include <errno.h>
#include <process.h>
#include <assert.h>
#include <time.h>
#include <utime.h>
#include <signal.h>
#include <ctype.h>
#include <mswsock.h>

#define	NO_SOCKET_REMAPS
#include "w32sock.h"

void
nt_loadWinSock(void)
{
	WORD	version;
	WSADATA	wsaData;
	int	iSockOpt = SO_SYNCHRONOUS_NONALERT;
	static	int	winsock_loaded = 0;

	if (winsock_loaded) return;

	version = MAKEWORD(2, 2);
	/* make sure we get version 1.1 or higher */
	if (WSAStartup(version, &wsaData)) {
		fprintf(stderr, "Failed to load WinSock\n");
		exit(1);
	}
	/* Enable the use of sockets as filehandles */
	setsockopt(INVALID_SOCKET, SOL_SOCKET, SO_OPENTYPE,
	    (char *)&iSockOpt, sizeof(iSockOpt));

	winsock_loaded = 1;
}

#define	OPEN_SOCK(x)	_open_osfhandle((intptr_t)(x),_O_RDWR|_O_BINARY)
#define TO_SOCK(x)	((SOCKET)_get_osfhandle(x))
#define SOCK_TEST(x, y)	if((x) == (y)) errno = WSAGetLastError()
#define SOCK_TEST_ERROR(x) SOCK_TEST(x, SOCKET_ERROR)

static int
socket_fd(SOCKET s)
{
	int fd;

	if (s == INVALID_SOCKET) {
		errno = WSAGetLastError();
		return (-1);
	}
	fd = OPEN_SOCK(s);
	if (fd < 0) {
		int saved = errno;
		closesocket(s);
		errno = saved;
	}
	return (fd);
}

int
nt_socket(int af, int type, int protocol)
{
	nt_loadWinSock();
	return (socket_fd(socket(af, type, protocol)));
}

int
nt_accept(int s, struct sockaddr *addr, int *addrlen)
{
	return (socket_fd(accept(TO_SOCK(s), addr, addrlen)));
}

int
nt_bind(int s, const struct sockaddr *addr, int addrlen)
{
	int	r;

	SOCK_TEST_ERROR(r = bind(TO_SOCK(s), addr, addrlen));
	return (r);
}

int
nt_connect(int s, const struct sockaddr *addr, int addrlen)
{
	int	r;

	SOCK_TEST_ERROR(r = connect(TO_SOCK(s), addr, addrlen));
	return (r);
}

int
nt_getpeername(int s, struct sockaddr *addr, int *addrlen)
{
	int	r;

	SOCK_TEST_ERROR(r = getpeername(TO_SOCK(s), addr, addrlen));
	return (r);
}

int
nt_getsockname(int s, struct sockaddr *addr, int *addrlen)
{
	int	r;

	SOCK_TEST_ERROR(r = getsockname(TO_SOCK(s), addr, addrlen));
	return (r);
}

int
nt_getsockopt(int s, int level, int optname, char *optval, int *optlen)
{
	int r;

	SOCK_TEST_ERROR(r = getsockopt(TO_SOCK(s), level, optname,
	    optval, optlen));
	return (r);
}

int
nt_setsockopt(int s, int level, int optname, const char *optval, int optlen)
{
	int	r;

	SOCK_TEST_ERROR(r = setsockopt(TO_SOCK(s), level, optname,
	    optval, optlen));
	return (r);
}

int
nt_send(int s, const char *buf, int len, int flags)
{
	int	r;

	SOCK_TEST_ERROR(r = send(TO_SOCK(s), buf, len, flags));
	return (r);
}

int
nt_sendto(int s, const char *buf, int len, int flags,
	const struct sockaddr *dst, int dstlen)
{
	int	r;

	SOCK_TEST_ERROR(r = sendto(TO_SOCK(s), buf, len, flags, dst, dstlen));
	return (r);
}

int
nt_recv(int s, char *buf, int len, int flags)
{
	int	r;

	SOCK_TEST_ERROR(r = recv(TO_SOCK(s), buf, len, flags));
	return (r);
}

int
nt_recvfrom(int s, char *buf, int len, int flags,
	struct sockaddr *src, int *srclen)
{
	int	r;

	SOCK_TEST_ERROR(r = recvfrom(TO_SOCK(s), buf, len, flags, src, srclen));
	return (r);
}

int
nt_listen(int s, int backlog)
{
	int	r;

	SOCK_TEST_ERROR(r = listen(TO_SOCK(s), backlog));
	return (r);
}

int
nt_closesocket(int s)
{
	SOCKET	sock = TO_SOCK(s);

	close(s);
	return (closesocket(sock));
}

int
nt_shutdown(int s, int how)
{
	int	r;

	SOCK_TEST_ERROR(r = shutdown(TO_SOCK(s), how));
	return (r);
}

/*
 * Our own wrapper for winsock's select() function.  On Windows, select can
 * _only_ be used for sockets.  So we translate the filenames to socket
 * handles and then call the real select.
 */

static void
fdset2sock(fd_set *fds)
{
	u_int i;

	for (i = 0; i < fds->fd_count; i++) {
		fds->fd_array[i] = TO_SOCK((int)fds->fd_array[i]);
	}
}

static void
sockset2fd(fd_set *fds, const fd_set *original)
{
	u_int i, j;

	for (i = 0; i < fds->fd_count; i++) {
		for (j = 0; j < original->fd_count; j++) {
			if (TO_SOCK((int)original->fd_array[j]) == fds->fd_array[i]) {
				fds->fd_array[i] = original->fd_array[j];
				break;
			}
		}
		assert(j < original->fd_count);
	}
}

int
nt_select(int n, fd_set *rfds, fd_set *wfds, fd_set *efds, struct timeval *t)
{
	fd_set r, w, e;
	int rc;

	if (rfds) { r = *rfds; fdset2sock(&r); }
	if (wfds) { w = *wfds; fdset2sock(&w); }
	if (efds) { e = *efds; fdset2sock(&e); }
	rc = select(n, rfds ? &r : NULL, wfds ? &w : NULL,
	    efds ? &e : NULL, t);
	if (rc == SOCKET_ERROR) {
		errno = WSAGetLastError();
		return (-1);
	}
	if (rfds) { sockset2fd(&r, rfds); *rfds = r; }
	if (wfds) { sockset2fd(&w, wfds); *wfds = w; }
	if (efds) { sockset2fd(&e, efds); *efds = e; }
	return (rc);
}
