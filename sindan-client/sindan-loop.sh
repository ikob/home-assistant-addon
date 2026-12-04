#!/usr/bin/with-contenv bashio
# sindan.sh every 180 s. Its output goes to the add-on log with the verbose
# option; otherwise only errors (stderr) and a line when a run fails.
cd /app/sindan-client/linux || exit 1
# With the Wi-Fi link, wait (up to 90 s) for its lease before the first run.
if bashio::config.true 'wifi_link'; then
  i=0
  until [ -s /run/wifi-link/dhcp4.lease ] || [ "$i" -ge 45 ]; do
    i=$(( i + 1 )); sleep 2
  done
  [ -s /run/wifi-link/dhcp4.lease ] || bashio::log.warning "wifi_link: no lease yet; measuring anyway"
fi
while true; do
  start=$(date +%s)
  if bashio::config.true 'verbose'; then
    ./sindan.sh
  else
    ./sindan.sh > /dev/null
  fi
  rc=$?
  if [ "$rc" -ne 0 ]; then
    bashio::log.warning "sindan.sh exited with ${rc} after $(( $(date +%s) - start ))s"
  fi
  sleep 180
done
