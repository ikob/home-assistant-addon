# Changelog

## 0.7.5

- inonius_v3cli v0.0.8-ant.4: POST records with connections identified by
  the connection itself and the start when a POST gets its connection.
- Raw speedtests get link_after, the Wi-Fi link right after the test (the
  idle rates before it understate the link). sindan-client 9eaef8e.

## 0.7.4

- `st_window_bytes` (default `1048576 wlan0=262144`): byte-count windows per
  interface, 256 KiB on Wi-Fi so that a window stays under the archive's
  100 ms bins (sindan-client d3e7356, ST_WINDOW_BYTES).

## 0.7.3

- inonius_v3cli v0.0.8-ant.3: every upload POST is recorded (connection,
  start, response, bytes), from which the archive computes the upload
  exactly (100 ms bins); TCP_NOTSENT_LOWAT no longer set.

## 0.7.2

- inonius_v3cli v0.0.8-ant.2: TCP_NOTSENT_LOWAT (128 KiB) on the speedtest
  sockets, so the upload windows follow the network rather than the send
  buffer (1G: window median 883-1029 instead of 1279-1871 Mbit/s).

## 0.7.1

- Byte-count windows of 1 MiB (sindan-client efbb041, ST_WINDOW_BYTES
  default), not 10 MiB: enough windows per test on Wi-Fi.

## 0.7.0

- The speedtest is kept as raw documents only: one JSON file per test and IP
  version in `/share/sindan/speedtest-raw` (result, labels, byte-count
  windows; a failed attempt is one document with `result.success` false),
  shipped by the perfSONAR Testpoint add-on (0.1.25, `speedtest_push`) to the
  archive's `sindan_speedtest_raw`. No more `sindan_speedtest.prom`; the
  `metrics` option is obsolete and ignored.
- inonius_v3cli: the ant fork (ikob/v3cli v0.0.8-ant.1), which records the
  byte-count windows.
- sindan-client e8ad8df.

## 0.6.0

- Wi-Fi link settings in collapsible sections: Security (radio buttons
  EAP-TLS / PEAP / PSK) and SSID, then one section per method
  (`wifi_link_eap_tls`, `wifi_link_peap`, `wifi_link_psk`) and Advanced
  (`wifi_link_advanced`: interface, route metric, routing table). Only the
  section of the selected method is read; the log names the ignored ones.
  The flat options of earlier versions are still read while the section
  fields are empty.

## 0.5.6

- translations/en.yaml did not parse (an unquoted ": " in a description), so
  the configuration page showed the raw option names; fixed.

## 0.5.5

- With the Wi-Fi link, a link that gets no DHCP lease is diagnosed as an
  IPv4 autoconf failure (it was reported as v4ifconf TBD and success).
  sindan-client: DHCP4_LEASE_FILE set means DHCP even before a lease exists.

## 0.5.4

- Wi-Fi link: `wifi_link_security` (dropdown EAP-TLS, PEAP, PSK) replaces
  `wifi_link_eap`; PSK (WPA2-Personal) with the passphrase in
  `wifi_link_password` (8-63 characters or 64 hex digits). A stored
  `wifi_link_eap` is still read while `wifi_link_security` is unset.

## 0.5.3

- The CA certificate field and DOCS say that a binary (DER) `.cer` must be
  converted to PEM first (`openssl x509 -inform der -in file.cer`). PEAP
  tested with eduroam (RIKEN, eduproxy.riken.jp).

## 0.5.2

- Wi-Fi link: PEAP (MSCHAPv2, e.g. eduroam) besides EAP-TLS:
  `wifi_link_eap` (TLS default, or PEAP), `wifi_link_password`,
  `wifi_link_anonymous_identity`. PEAP requires the CA certificate and
  `wifi_link_domain_suffix_match`, so the password only goes to the right
  RADIUS server.

## 0.5.1

- Only the add-on that released the Wi-Fi link's interface from
  NetworkManager hands it back (marker in /data): with the link off, this
  add-on no longer takes the interface from the perfSONAR Testpoint add-on
  that uses it (same scripts as Testpoint 0.1.20).

## 0.5.0

- Measurement Wi-Fi link (EAP-TLS): `wifi_link` and `wifi_link_*` options,
  certificates and key as pasted PEM. SINDAN then diagnoses that link
  (IFTYPE Wi-Fi) with its tests bound to it, as it is not the default route,
  and with the link's own name servers and DHCP lease (sindan-client
  577eed2: BIND_DEVNAME, NAMESERVERS_FILE, DHCP4_LEASE_FILE). Same scripts as
  the perfSONAR Testpoint add-on's Wi-Fi link; `host_dbus`, `timeout: 60`.
- Option names and descriptions (translations/en.yaml).

## 0.4.0

- sindan-client is built into the image at a fixed commit (b09cfd9, branch
  `ant`: upstream SINDAN merged, common/ layout) with the iNonius CLI v0.0.8
  (checksum checked); a start no longer clones GitHub, and a new commit
  reaches the sensors only with a new add-on version.
- Defaults `iftype: Ethernet`, `devname: end0` (wired Raspberry Pi); a missing
  interface is reported at start.
- `verbose`, `ssh4_srvs`, `ssh6_srvs`, `url_*` now go into sindan.conf
  (verbose and the SSH targets had no effect before).
- Errors of sindan.sh/sendlog.sh are in the add-on log (the output of
  sindan.sh was discarded); results not yet sent are kept in `/data/log`.
- sindan.conf comes from the client's sindan.conf.example (the add-on's own
  copy, and crontab, are removed).
- Architectures aarch64 and amd64 (build.yaml); chromium, npm and puppeteer
  removed. DOCS.md added.

## 0.3.3

- Wi-Fi lock in `/share/sindan/lock` (SINDAN `WLAN_LOCK_DIR`): SINDAN's Wi-Fi
  scan and the speedtests on a Wi-Fi interface hold it, and so does the
  perfSONAR Testpoint add-on's Wi-Fi exporter, so a scan (which stalls traffic
  for seconds) never runs during a speedtest on the same radio.

## 0.3.2

- `st_extra_devnames` (default empty): comma-separated interfaces (e.g.
  `wlan0`) on which the same `st_srvs` are also measured, bound to the
  interface, right after SINDAN's own speedtest. Metrics only, the SINDAN
  logs are unchanged. The interface must be up and configured by someone
  else (for example a measurement-only Wi-Fi that does not carry the default
  route).
- The speedtest metrics carry an `interface` label (`devname` for SINDAN's
  own run).

## 0.3.1

- Drop the push agent (`push_*` options) again: pushing host metrics is
  transport, which belongs on the perfSONAR side (perfSONAR Testpoint add-on),
  not in SINDAN. This add-on only writes the metrics to `/share/sindan/metrics`.

## 0.3.0

- Options for the measured interface and the speedtest, written into
  `sindan.conf` at start: `iftype`, `devname`, `wlan_scan_devname` (scan the
  Wi-Fi neighbourhood on a separate, unassociated interface while diagnosing
  over e.g. Ethernet), `do_speedtest`, `st_srvs`, `st_interval` (at most one
  iNonius speedtest per interval; default 3600 s, 0 = every run).
- `metrics` (default on): SINDAN's iNonius speedtest result is also written as
  Prometheus textfile metrics to `/share/sindan/metrics/sindan_speedtest.prom`.
  The perfSONAR Testpoint add-on's node_exporter serves that directory, so the
  archive pulls these with the host metrics.
- `push_*` (default off): a push agent sends `/share/sindan/metrics` to the
  archive's OpenSearch (`prometheus_node`) for hosts the archive cannot poll.
- Install `jq` and `python3` explicitly.

## 0.2.0

- Drop perfSONAR support: the `mode` option (SINDAN server upload only), the
  OpenSearch upload (`os_*` options) and the Wi-Fi exporter (`exporter*`
  options, node_exporter). perfSONAR integration now lives in the perfSONAR
  Testpoint add-on (`wifi_exporter`), served with perfSONAR's host metrics.
- The SINDAN client is still fetched from the `opensearch` branch of
  ikob/sindan-client, which carries the `iw scan` timeout and the
  `parse_wlan_scan` fixes.

## 0.1.5

- `exporter` now defaults to `false`. On a perfSONAR node, run the Wi-Fi
  exporter in the perfSONAR Testpoint add-on instead (`wifi_exporter`): it is
  served with perfSONAR's host metrics, and that add-on's node_exporter needs
  port 9100, which this exporter would otherwise hold. Existing installs keep
  their saved value; turn it off by hand there.

## 0.1.4

- Add a Prometheus exporter for the Wi-Fi neighbour scan
  (`sindan_exporter.sh`, served by node_exporter's textfile collector on the
  host network). Options: `exporter` (on/off), `exporter_port` (default 9100),
  `exporter_interval` (default 600 s; also the upper bound on how often a real
  scan is triggered). Runs in either upload mode.

## 0.1.3

- Install `sudo` in the image so `install.sh` (run at startup) works; it uses
  `sudo apt` to add the one package not baked into the image (`jq`).

## 0.1.2

- Add an `os_host` option: the stable observation-point / exporter "instance"
  label for the OpenSearch push. A fixed Wi-Fi sensor needs a stable id, not the
  ephemeral container hostname; if empty it falls back to `$(hostname)`.
- Uploader (`sendlog_opensearch.sh`) no longer emits `campaign` as a label
  (unbounded per-run cardinality); it stays only in `_id` for idempotency.

## 0.1.1

- Add a `mode` option: `SINDAN` uploads to the SINDAN server (`sendlog.sh`),
  `perfSONAR` pushes to OpenSearch (`sendlog_opensearch.sh`).
- Add OpenSearch options (`os_url`, `os_index_prefix`, `os_user`, `os_pass`,
  `os_insecure`); credentials come from the add-on options, not the source.

## 0.0.1

- Initial release.
