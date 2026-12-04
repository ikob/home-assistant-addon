#!/usr/bin/with-contenv bashio
# sindan.sh every 180 s. Its output goes to the add-on log with the verbose
# option; otherwise only errors (stderr) and a line when a run fails.
cd /app/sindan-client/linux || exit 1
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
