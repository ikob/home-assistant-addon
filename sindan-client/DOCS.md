# SINDAN Client — Documentation

Runs the [SINDAN](https://www.sindan-net.com) client on the Home Assistant
host: `sindan.sh` diagnoses the network every 180 s (datalink to
application layer) and `sendlog.sh` uploads the results to the SINDAN server
every 300 s. The iNonius speedtest runs at most once per `st_interval`; each
test (failed attempts too) is also kept as a raw document in
`/share/sindan/speedtest-raw`: the result, its labels and the byte-count
windows of the download/upload (the time at every 10 MiB over all streams,
recorded by the ant fork of inonius_v3cli). The perfSONAR Testpoint add-on
ships them to the archive (option `speedtest_push`), whose SINDAN speedtest
dashboards and alerts read them. Files older than 7 days are removed.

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
endpoints are measured right after, bound to the interface. Raw documents
only (label `interface`, with SSID/BSSID and link rates for Wi-Fi).

### `st_window_bytes`
Size of the byte-count windows in the raw speedtests: a default and
`<interface>=<bytes>` pairs (default `1048576 wlan0=262144`). The archive
evaluates the speedtests in 100 ms bins; a window should last well under that
(1 MiB is 9 ms at 1 Gbit/s, but 220 ms at 38 Mbit/s, hence 256 KiB on Wi-Fi).
Only the resolution of the raw data; the measurement (iNonius) is the same.

### `metrics`
Obsolete since 0.7.0 and ignored: the speedtest is no longer written as
textfile metrics (`/share/sindan/metrics/sindan_speedtest.prom` is removed).

### `url_sindan` / `url_campaign`
Upload URLs of the SINDAN server (fluentd). Defaults: the SINDAN project's.
Results not yet accepted stay in `/data/log` and are sent later.

### `ssh4_srvs` / `ssh6_srvs`
SSH servers whose host key is checked (`<host>` or `<host>_<keytype>`;
ed25519 when no key type is given).

### `verbose`
Show the measurement output in the add-on log (default off: only errors).

## Measurement Wi-Fi link (EAP-TLS)

With `wifi_link` on, the add-on associates the interface (Advanced, default
`wlan0`) with a WPA network (Security: EAP-TLS, PEAP or PSK) and SINDAN diagnoses that link
instead of `iftype`/`devname`. The link never becomes the host's default
route (wired stays preferred: route metric (Advanced), default 600),
so the tests are bound to it (`BIND_DEVNAME`: ping, traceroute, curl and the
speedtest on the interface, DNS and port checks from its address; the SSH
host key check cannot be bound and follows the routing table). The name
servers and the DHCP lease SINDAN checks are the link's own.

Home Assistant OS cannot do EAP-TLS itself (its wpa_supplicant has no EAP),
so wpa_supplicant and udhcpc run in the add-on, and the interface is
released from the host's NetworkManager while the add-on runs (host D-Bus)
and handed back when it stops. The mechanism is the same as the Wi-Fi link
of the perfSONAR Testpoint add-on: switch it on in only one of the two for
the same interface, and not on the interface Home Assistant itself uses.

The main settings are `wifi_link` (on/off), **Security**
(`wifi_link_security`, radio buttons: `EAP-TLS` default, `PEAP`, `PSK`) and
**SSID** (`wifi_link_ssid`). Below them is one collapsible section per
method; only the section of the selected method is read, the others are
ignored (the form cannot disable them; the log says which were ignored).

- **EAP-TLS settings** (`wifi_link_eap_tls`): identity, CA certificate,
  client certificate, private key (all required), private key password,
  RADIUS server name (`domain_suffix_match`).
- **PEAP settings** (`wifi_link_peap`, MSCHAPv2, e.g. eduroam): user name,
  password, CA certificate and RADIUS server name (all required: the TLS
  tunnel to the RADIUS server is all that protects the password), optional
  outer identity.
- **PSK settings** (`wifi_link_psk`, WPA2-Personal): passphrase (8-63
  characters, or 64 hex digits).
- **Advanced** (`wifi_link_advanced`): interface (default `wlan0`; not the
  interface Home Assistant itself uses), route metric (default 600, above the
  wired route) and routing table / rule priority of the source rule (default
  600).

Certificates and keys are pasted as PEM: the file as it is, from the
`-----BEGIN` line to the `-----END` line. The fields are one line (no
multi-line text box), so the line breaks disappear when pasted; the add-on
restores them. A binary (DER) `.cer` must be converted first
(`openssl x509 -inform der -in file.cer`); an encrypted key must be PKCS#8
(`-----BEGIN ENCRYPTED PRIVATE KEY-----`; `openssl pkcs8 -topk8`). Key fields
are masked. The settings are included in Home Assistant backups; protect
them.

Settings from versions before 0.1.24 (Testpoint) / 0.6.0 (SINDAN Client)
with flat names (`wifi_link_identity`, `wifi_link_ca_cert`, ...) are still
read when the section field is empty.

## Troubleshooting

- **No results at the SINDAN server** — check `url_sindan` and that the host
  reaches it; files waiting in `/data/log` are listed with `verbose`.
- **`interface ... not found`** — set `devname` (`ip link` on the host).
- **Wi-Fi link not up** — the log lines starting with `[wifi-link]` show the
  option errors, the association and the lease.
- **No speedtests at the archive** — `st_interval` passed since the last test
  (files in `/share/sindan/speedtest-raw`), and the perfSONAR Testpoint
  add-on running with `speedtest_push` on.
