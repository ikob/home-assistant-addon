# SINDAN Client — Documentation

Runs the [SINDAN](https://www.sindan-net.com) client on the Home Assistant
host: `sindan.sh` diagnoses the network every 180 s (datalink to
application layer) and `sendlog.sh` uploads the results to the SINDAN server
every 300 s. The iNonius speedtest runs at most once per `st_interval`; its
results are also written as Prometheus textfile metrics to
`/share/sindan/metrics`, where the perfSONAR Testpoint add-on's node_exporter
serves them with the host metrics.

The client is built into the image (sindan-client commit in the start-up log
line); a start does not need GitHub.

## Install

1. Add the repository `https://github.com/ikob/home-assistant-addon` (branch
   `HA-OS`) to the add-on store, install **SINDAN-client** (built on the
   device, a few minutes).
2. Set `iftype` and `devname` to the interface to measure (below), start.
3. The log shows the client version and the settings; with `verbose` it shows
   every measurement.

## Options

### `iftype` / `devname`
Type and name of the interface that is diagnosed. Default `Ethernet` / `end0`
(wired Raspberry Pi). Wi-Fi: `Wi-Fi` / `wlan0`. A missing interface is
reported in the log at start.

### `wlan_scan_devname`
Optional. Wi-Fi interface on which the neighbourhood is scanned when `iftype`
is not Wi-Fi (e.g. diagnose over `end0`, scan on `wlan0`). Scans take the
shared Wi-Fi lock in `/share/sindan/lock`, so they never overlap a speedtest
on the same radio.

### `do_speedtest` / `st_srvs` / `st_interval`
iNonius speedtest on or off, its endpoint(s) (comma separated) and the
minimum seconds between tests (default 3600; 0 = every run). The time of the
last test is kept in `/data`, so a restart does not trigger an extra test.

### `st_extra_devnames`
Optional. Interfaces (comma separated, e.g. `wlan0`) on which the same
endpoints are measured right after, bound to the interface. Metrics only
(label `interface`, with SSID/BSSID and link rates for Wi-Fi).

### `metrics`
Write `/share/sindan/metrics/sindan_speedtest.prom` (default on).

### `url_sindan` / `url_campaign`
Upload URLs of the SINDAN server (fluentd). Defaults: the SINDAN project's.
Results not yet accepted stay in `/data/log` and are sent later.

### `ssh4_srvs` / `ssh6_srvs`
SSH servers whose host key is checked (`<host>` or `<host>_<keytype>`;
ed25519 when no key type is given).

### `verbose`
Show the measurement output in the add-on log (default off: only errors).

## Troubleshooting

- **No results at the SINDAN server** — check `url_sindan` and that the host
  reaches it; files waiting in `/data/log` are listed with `verbose`.
- **`interface ... not found`** — set `devname` (`ip link` on the host).
- **No speedtest metrics** — `metrics` on, and `st_interval` passed since the
  last test; the perfSONAR Testpoint add-on must be running to serve them.
