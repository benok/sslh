ARG DEBIAN_VERSION="trixie-slim"
ARG TARGET_ARCH="library"
#ARG MAKE_ARGS=""
# fork / select /ev
ARG VARIANT="select"
# for fork
##ARG DEV_LIBS='libbsd-dev'
##ARG RUN_LIBS='libbsd0'
# for ev
##ARG DEV_LIBS='libev-dev'
##ARG RUN_LIBS='libev4t64'

FROM docker.io/${TARGET_ARCH}/debian:${DEBIAN_VERSION} AS build
ARG MAKE_ARGS
ARG VARIANT
ARG DEV_LIBS

WORKDIR /sslh

RUN apt-get update  && \
    apt-get install -y \
        'build-essential' \
        'libpcre2-dev' \
        'libconfig-dev' \
        'libwrap0-dev' \
        'libcap-dev' \
        ${DEV_LIBS} \
        'perl' \
        ;

COPY . /sslh

RUN set -x; ./configure && make sslh-${VARIANT} ${MAKE_ARGS} && strip sslh-${VARIANT}

FROM docker.io/${TARGET_ARCH}/debian:${DEBIAN_VERSION}
ARG VARIANT
ARG RUN_LIBS

COPY --from=build "/sslh/sslh-$VARIANT" "/usr/local/bin/sslh"
RUN apt-get update  && \
    apt-get install -y \
        'adduser' \
        'libpcre2-posix3' \
        'libconfig11' \
        'libwrap0' \
        'libcap2' \
        'libcap2-bin' \
        'libpcre2-posix3' \
	'iptables' \
	'iproute2' \
        ${RUN_LIBS} && \
    adduser --system --shell '/bin/sh' --disabled-password sslh && \
    setcap cap_net_bind_service,cap_net_raw+ep /usr/local/bin/sslh && \
    apt-get purge -y \
	'adduser' && \
    apt-get clean && \
    rm -rf /var/lib/apt/lists/*

COPY "./container-entrypoint.sh" "/init"
ENTRYPOINT [ "/init" ]

# required for updating iptables
USER root:root
