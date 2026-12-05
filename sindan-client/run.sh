#!/usr/bin/with-contenv bashio
# SINDAN Client add-on. sindan-client is in the image (/app/sindan-client,
# commit in REF); this writes sindan.conf from the add-on options and starts
# the measurement and upload loops.

SINDAN=/app/sindan-client/linux
CONF="${SINDAN}/sindan.conf"
METRICS_DIR=/share/sindan/metrics
RAW_DIR=/share/sindan/speedtest-raw

bashio::log.info "SINDAN client $(cat /app/sindan-client/common/VERSION 2>/dev/null || echo '?')" \
                 "(sindan-client $(cut -c1-12 /app/sindan-client/REF 2>/dev/null || echo '?'))"
if [ ! -x "${SINDAN}/sindan.sh" ] || [ ! -x "${SINDAN}/bin/inonius_v3cli" ]; then
  bashio::exit.nok "sindan-client is missing from the image (${SINDAN})"
fi

# sindan.conf: the example of this sindan-client commit, with the add-on
# options set in it (its values are readonly, so they are rewritten in the
# file, not overridden in the environment).
cp "${SINDAN}/sindan.conf.example" "${CONF}" || bashio::exit.nok "cannot write ${CONF}"
set_conf() {
  local line
  line="readonly $1=$(printf '%q' "$2")"
  if grep -q "^readonly $1=" "${CONF}"; then
    sed -i "s|^readonly $1=.*|$(printf '%s' "$line" | sed 's/[&|\\]/\\&/g')|" "${CONF}"
  else
    echo "$line" >> "${CONF}"
  fi
}
# SSH targets are <FQDN>_<keytype>; a plain host name gets ed25519.
ssh_srv() {
  case "$1" in
    *_*) echo "$1" ;;
    "") echo "" ;;
    *) echo "$1_ed25519" ;;
  esac
}
set_conf URL_CAMPAIGN "$(bashio::config 'url_campaign')"
set_conf URL_SINDAN "$(bashio::config 'url_sindan')"
set_conf VERBOSE "$(bashio::config.true 'verbose' && echo yes || echo no)"
set_conf SSH4_SRVS "$(ssh_srv "$(bashio::config 'ssh4_srvs')")"
set_conf SSH6_SRVS "$(ssh_srv "$(bashio::config 'ssh6_srvs')")"
set_conf IFTYPE "$(bashio::config 'iftype')"
set_conf DEVNAME "$(bashio::config 'devname')"
set_conf WLAN_SCAN_DEVNAME "$(bashio::config 'wlan_scan_devname' '')"
set_conf DO_SPEEDTEST "$(bashio::config.true 'do_speedtest' && echo yes || echo no)"
set_conf ST_SRVS "$(bashio::config 'st_srvs')"
set_conf ST_INTERVAL "$(bashio::config 'st_interval')"
# Also measure the ST_SRVS bound to these interfaces.
set_conf ST_EXTRA_DEVNAMES "$(bashio::config 'st_extra_devnames' '')"
# Wi-Fi locks shared with the perfSONAR Testpoint add-on's Wi-Fi exporter:
# scans and Wi-Fi speedtests on one radio never overlap.
mkdir -p /share/sindan/lock
set_conf WLAN_LOCK_DIR /share/sindan/lock
# Persistent, so an add-on restart does not trigger an extra speedtest.
set_conf ST_STAMPFILE /data/sindan_speedtest.stamp
# The speedtest is kept as raw documents only (result, labels, byte-count
# windows; failed attempts too), shipped by the perfSONAR Testpoint add-on
# (speedtest_push) to the archive's sindan_speedtest_raw. No textfile
# metrics: the archive's dashboards and alerts read the raw documents.
mkdir -p "${RAW_DIR}"
set_conf ST_RAW_DIR "${RAW_DIR}"
set_conf ST_RAW_KEEP_DAYS 7
# Byte-count windows: a default and <interface>=<bytes>; smaller on Wi-Fi so
# a window stays under the archive's 100 ms bins (256 KiB: ~55 ms at 38 Mbit/s).
set_conf ST_WINDOW_BYTES "$(bashio::config 'st_window_bytes' '1048576 wlan0=262144')"
set_conf PROM_TEXTFILE_DIR ""
rm -f "${METRICS_DIR}/sindan_speedtest.prom"

# Measurement Wi-Fi link (EAP-TLS): SINDAN then diagnoses that link. It is
# not the default route, so the tests are bound to it (BIND_DEVNAME), and the
# name servers and DHCP lease come from its DHCP client.
if bashio::config.true 'wifi_link'; then
  WL_IF="$(jq -r '(.wifi_link_advanced.interface // .wifi_link_interface // "") | if . == "" then "wlan0" else . end' /data/options.json)"
  set_conf IFTYPE Wi-Fi
  set_conf DEVNAME "${WL_IF}"
  set_conf BIND_DEVNAME yes
  set_conf NAMESERVERS_FILE /run/wifi-link/resolv.conf
  set_conf DHCP4_LEASE_FILE /run/wifi-link/dhcp4.lease
  bashio::log.info "wifi_link: SINDAN diagnoses ${WL_IF} (IFTYPE Wi-Fi, tests bound to it); iftype/devname options are not used"
else
  set_conf BIND_DEVNAME no
  set_conf NAMESERVERS_FILE ""
  set_conf DHCP4_LEASE_FILE ""
fi
# Settings of the link (shared script with the perfSONAR Testpoint add-on);
# with wifi_link off it only hands the interface back if needed.
/usr/local/bin/wifi-link-config.sh
DEVNAME_EFF="$(sed -n "s/^readonly DEVNAME=//p" "${CONF}")"
IFTYPE_EFF="$(sed -n "s/^readonly IFTYPE=//p" "${CONF}")"

# Logs not yet sent survive a restart.
mkdir -p /data/log
rm -rf "${SINDAN}/log"
ln -s /data/log "${SINDAN}/log"

if [ ! -d "/sys/class/net/${DEVNAME_EFF}" ]; then
  bashio::log.warning "interface ${DEVNAME_EFF} not found (option devname; wired Raspberry Pi: end0)"
fi
bashio::log.info "IFTYPE=${IFTYPE_EFF} DEVNAME=${DEVNAME_EFF} WLAN_SCAN_DEVNAME=$(bashio::config 'wlan_scan_devname' '')"
bashio::log.info "speedtest=$(bashio::config 'do_speedtest') every >=$(bashio::config 'st_interval')s extra=$(bashio::config 'st_extra_devnames' ''), raw documents in ${RAW_DIR}"
bashio::log.info "upload to $(bashio::config 'url_sindan')"

# The Wi-Fi link, restarted if wpa_supplicant or udhcpc dies (exit 1); it
# exits 0 when disabled.
( while true; do
    /usr/local/bin/wifi-link.sh && break
    sleep 10
  done ) &
/app/sindan-loop.sh &
/app/sendlog-loop.sh &
wait
