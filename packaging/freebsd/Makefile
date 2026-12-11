# Reference port fragment; finalize release metadata and pkg-plist before submission.
PORTNAME=	bitkeeper
DISTVERSION=	7.3.3.g20261211
CATEGORIES=	devel
MAINTAINER=	maintainer@example.invalid
COMMENT=	Distributed source control system
WWW=		https://github.com/lukascernohorsky/bitkeeper
LICENSE=	APACHE20
LICENSE_FILE=	${WRKSRC}/LICENSE
USES=		gmake pkgconfig ghostscript:build
USE_GITHUB=	yes
GH_ACCOUNT=	lukascernohorsky
GH_TAGNAME=	580b205a79eb
BUILD_DEPENDS=	gperf:devel/gperf groff:textproc/groff bison:devel/bison flex:textproc/flex \
		tclsh8.6:lang/tcl86 wish8.6:x11-toolkits/tk86
LIB_DEPENDS=	libtommath.so:math/libtommath libtomcrypt.so:security/libtomcrypt \
		libpcre2-8.so:devel/pcre2 liblz4.so:archivers/liblz4
RUN_DEPENDS=	tclsh8.6:lang/tcl86 wish8.6:x11-toolkits/tk86

do-configure:
	cd ${WRKSRC} && ${SETENV} ${CONFIGURE_ENV} TCLSH=${LOCALBASE}/bin/tclsh8.6 \
		WISH=${LOCALBASE}/bin/wish8.6 ./configure --prefix=${PREFIX} \
		--libexecdir=${PREFIX}/libexec/bitkeeper --with-deps=system

do-build:
	cd ${WRKSRC} && ${SETENV} ${MAKE_ENV} ${GMAKE} -j${MAKE_JOBS_NUMBER}

do-install:
	cd ${WRKSRC} && ${SETENV} ${MAKE_ENV} ${GMAKE} install DESTDIR=${STAGEDIR}

.include <bsd.port.mk>
