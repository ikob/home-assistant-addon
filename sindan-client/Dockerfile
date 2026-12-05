ARG BUILD_FROM
FROM ${BUILD_FROM}

ARG BUILD_ARCH
# sindan-client (github.com/ikob/sindan-client, branch ant) and the iNonius
# speedtest CLI are fixed at build time: a new commit reaches the sensors only
# with a new add-on version, and a start needs no GitHub.
ARG SINDAN_REF=9eaef8e86ae49c093bac6d41f202d87917151d44
# iNonius v3cli with byte-count windows of the download/upload (ant fork,
# ikob/v3cli v0.0.8-ant.4; upstream inonius/v3cli v0.0.8 plus --window-bytes
# and the record of every upload POST, windows.upload.posts)
ARG V3CLI_URL=https://github.com/ikob/v3cli/releases/download/v0.0.8-ant.4
ARG V3CLI_SHA256_aarch64=fd5dea3f3574d8ea07cf4465432023b6784b9f0b5ecd2ab9aed4e397e318dba8
ARG V3CLI_SHA256_amd64=fd65dc6b606e872ee258cffad2790dfcaa464f5f3a4980dc6b145965ac32b541

RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates \
    curl \
    jq \
    bc \
    iw \
    wireless-tools \
    iproute2 \
    iputils-ping \
    traceroute \
    netcat-openbsd \
    uuid-runtime \
    ndisc6 \
    dnsutils \
    perl \
    wpasupplicant \
    udhcpc \
    nftables \
    dbus \
    python3-minimal \
 && rm -rf /var/lib/apt/lists/*

# Measurement Wi-Fi link (EAP-TLS), the same files as in the perfSONAR
# Testpoint add-on (keep identical): wifi-link-config.sh writes the settings
# from the options, wifi-link.sh runs wpa_supplicant and udhcpc.
COPY wifi-link/wifi-link.sh wifi-link/wifi-link-udhcpc.sh wifi-link/wifi-link-config.sh \
     wifi-link/pem-normalize.py /usr/local/bin/
RUN chmod +x /usr/local/bin/wifi-link.sh /usr/local/bin/wifi-link-udhcpc.sh \
             /usr/local/bin/wifi-link-config.sh /usr/local/bin/pem-normalize.py
# On stop the Wi-Fi link hands the interface back to NetworkManager; give it
# time before s6 kills the remaining processes (default 3 s).
ENV S6_KILL_GRACETIME=20000

RUN mkdir -p /app \
 && curl -fsSL "https://github.com/ikob/sindan-client/archive/${SINDAN_REF}.tar.gz" \
    | tar -xz -C /app \
 && mv "/app/sindan-client-${SINDAN_REF}" /app/sindan-client \
 && echo "${SINDAN_REF}" > /app/sindan-client/REF \
 && case "${BUILD_ARCH}" in \
      aarch64) v3=arm64; sum="${V3CLI_SHA256_aarch64}" ;; \
      amd64) v3=amd64; sum="${V3CLI_SHA256_amd64}" ;; \
      *) echo "unsupported arch ${BUILD_ARCH}" >&2; exit 1 ;; \
    esac \
 && mkdir -p /app/sindan-client/linux/bin \
 && curl -fsSL -o /app/sindan-client/linux/bin/inonius_v3cli \
    "${V3CLI_URL}/inonius_v3cli-linux-${v3}" \
 && echo "${sum}  /app/sindan-client/linux/bin/inonius_v3cli" | sha256sum -c - \
 && chmod +x /app/sindan-client/linux/bin/inonius_v3cli

COPY run.sh /run.sh
COPY sindan-loop.sh sendlog-loop.sh /app/
RUN chmod a+x /run.sh /app/sindan-loop.sh /app/sendlog-loop.sh

CMD [ "/run.sh" ]
