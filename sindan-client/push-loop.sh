#!/usr/bin/with-contenv bashio
# Metrics push agent: for hosts the perfSONAR archive cannot poll. Sends the
# Prometheus textfile metrics in /share/sindan/metrics (this add-on's and the
# perfSONAR Testpoint's, e.g. the Wi-Fi neighbours) into the archive's
# OpenSearch as prometheus_node documents, in the shape of the archive's own
# pull (SINDAN's metrics_push_agent.py). Outbound HTTPS only; batches that
# cannot be delivered are spooled under /data and re-sent.

if ! bashio::config.true 'push_agent'; then
  bashio::log.info "push agent disabled"
  exit 0
fi
export PUSH_OS_URL=$(bashio::config 'push_url' '')
export PUSH_META_ID=$(bashio::config 'push_meta_id' '')
if [ -z "${PUSH_OS_URL}" ] || [ -z "${PUSH_META_ID}" ]; then
  bashio::log.warning "push agent: push_url and push_meta_id are required; not started"
  exit 0
fi
export PUSH_SCRAPE_URL=file:///share/sindan/metrics
export PUSH_INTERVAL=$(bashio::config 'push_interval')
export PUSH_OS_INSECURE=$(bashio::config.true 'push_insecure' && echo yes || echo no)
export PUSH_SPOOL_DIR=/data/metrics-push-spool
export PUSH_OS_AUTH_FILE=/data/metrics-push-auth
( umask 077
  user=$(bashio::config 'push_user' '')
  { [ -n "${user}" ] && printf '%s:%s\n' "${user}" "$(bashio::config 'push_password' '')"; true; } \
    > "${PUSH_OS_AUTH_FILE}" )
bashio::log.info "push agent: ${PUSH_SCRAPE_URL} -> ${PUSH_OS_URL} as '${PUSH_META_ID}' every ${PUSH_INTERVAL}s"
while true
do
  python3 /app/sindan-client/linux/metrics_push_agent.py
  bashio::log.warning "push agent exited ($?); restarting in 60s"
  sleep 60
done
