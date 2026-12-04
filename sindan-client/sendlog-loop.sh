#!/usr/bin/with-contenv bashio
# sendlog.sh every 300 s: results (log/*.json, kept in /data/log) to the
# SINDAN server; a file is removed once it was accepted.
cd /app/sindan-client/linux || exit 1
while true; do
  ./sendlog.sh
  rc=$?
  if [ "$rc" -ne 0 ]; then
    bashio::log.warning "sendlog.sh exited with ${rc}"
  fi
  sleep 300
done
