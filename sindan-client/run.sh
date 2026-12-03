#!/usr/bin/with-contenv bashio

export URL_CAMPAIGN=$(bashio::config 'url_campaign')
export URL_SINDAN=$(bashio::config 'url_sindan')

bashio::log.info "SINDAN add-on starting"
bashio::log.info "URL_CAMPAIGN=${URL_CAMPAIGN}"
bashio::log.info "URL_SINDAN=${URL_SINDAN}"

# Fetch the SINDAN client from the repo.
cd /app
git clone -b opensearch --depth 1 https://github.com/ikob/sindan-client.git && \
cd sindan-client/linux
./install.sh
ln -sf /app/sindan.conf /app/sindan-client/linux/sindan.conf
cd /app

# Apply the add-on options to sindan.conf (its values are readonly, so they
# are rewritten in the file, not overridden in the environment).
set_conf() {
  local line
  line="readonly $1=$(printf '%q' "$2")"
  if grep -q "^readonly $1=" /app/sindan.conf; then
    sed -i "s|^readonly $1=.*|$(printf '%s' "$line" | sed 's/[&|\\]/\\&/g')|" /app/sindan.conf
  else
    echo "$line" >> /app/sindan.conf
  fi
}
METRICS_DIR=/share/sindan/metrics
set_conf IFTYPE "$(bashio::config 'iftype')"
set_conf DEVNAME "$(bashio::config 'devname')"
set_conf WLAN_SCAN_DEVNAME "$(bashio::config 'wlan_scan_devname' '')"
set_conf DO_SPEEDTEST "$(bashio::config.true 'do_speedtest' && echo yes || echo no)"
set_conf ST_SRVS "$(bashio::config 'st_srvs')"
set_conf ST_INTERVAL "$(bashio::config 'st_interval')"
# Also measure the ST_SRVS bound to these interfaces (metrics only).
set_conf ST_EXTRA_DEVNAMES "$(bashio::config 'st_extra_devnames' '')"
# Wi-Fi locks shared with the perfSONAR Testpoint add-on's Wi-Fi exporter:
# scans and Wi-Fi speedtests on one radio never overlap.
set_conf WLAN_LOCK_DIR /share/sindan/lock
# Persistent, so an add-on restart does not trigger an extra speedtest.
set_conf ST_STAMPFILE /data/sindan_speedtest.stamp
if bashio::config.true 'metrics'; then
  mkdir -p "${METRICS_DIR}"
  set_conf PROM_TEXTFILE_DIR "${METRICS_DIR}"
else
  set_conf PROM_TEXTFILE_DIR ""
  rm -f "${METRICS_DIR}/sindan_speedtest.prom"
fi
bashio::log.info "IFTYPE=$(bashio::config 'iftype') DEVNAME=$(bashio::config 'devname') WLAN_SCAN_DEVNAME=$(bashio::config 'wlan_scan_devname' '')"
bashio::log.info "speedtest=$(bashio::config 'do_speedtest') every >=$(bashio::config 'st_interval')s extra=$(bashio::config 'st_extra_devnames' ''), metrics=$(bashio::config 'metrics') (${METRICS_DIR})"

# Measurement loop (produces log/*.json) and upload to the SINDAN server.
/app/sindan-loop.sh 1>/dev/null 2>/dev/null &
/app/sendlog-loop.sh &

tail -f /dev/null
