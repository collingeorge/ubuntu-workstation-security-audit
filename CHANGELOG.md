# Changelog

## workstation-security-audit -- first-run refinement

Reduced false-positive WARN volume in --threat mode based on initial test
results on an Ubuntu 24.04 workstation.

### Reclassified

- **/etc/modules-load.d**: Added `msr.conf` to known list. Known entries
  report PASS with count; unrecognized filenames report WARN.
- **/etc/systemd/system**: Three-tier classification:
  - Packaged units (snap mounts, livepatch, cloud-init, whoopsie, cups,
    postfix, ModemManager, colord, etc.) -- counted silently, reported as
    PASS aggregate.
  - Known local hardening/tuning units (operator-installed services matching
    `KNOWN_LOCAL_UNITS_RE`) -- WARN (expected but flagged for operator review).
  - Unrecognized units -- WARN (unchanged).
- **~/.config/autostart**: Standard GNOME/desktop entries (gnome-keyring,
  org.gnome.SettingsDaemon.*, im-launch, orca, at-spi-dbus-bus, tracker,
  etc.) -- counted silently, reported as PASS aggregate. Custom entries WARN.
- **EFI boot entries**: OEM firmware paths (SurfaceFrontPage, PXE Network,
  USB Storage, Internal Storage) recognized alongside OS paths. Only
  unrecognized EFI entries WARN.
- **rkhunter /dev/shm**: Mutter/Wayland/browser/PulseAudio shared-memory
  objects filtered from rkhunter warnings; reported as PASS summary.
- **rkhunter hostname mismatch**: Separated into its own WARN with remediation
  guidance (`sudo rkhunter --propupd`).

### Changed

- **LUKS/encryption**: Distinguishes root filesystem encryption from non-root
  encrypted containers. Reports INFO when containers are present but root is
  not encrypted, PASS when root is encrypted, FAIL when no encryption is found.
- **Deleted files held open (lsof +L1)**: Separates benign entries (memfd,
  /dev/shm, fontconfig cache, locale, i915) from unrecognized entries.
  Reports PASS with count when all entries are benign; WARN with detail for
  unrecognized entries only.

### Unchanged

- **World-writable file detection**: No change.

---

## workstation-security-audit -- initial merge

Merged `baseline-security-check` and `ghost-hunter` into a single audit script.

### Merged (selected implementation per check)

- **WARP status** -- ghost-hunter implementation with colo/POP reporting
- **Cloudflare trace** -- ghost-hunter (includes warp=plus detection)
- **Firewall/nftables** -- combined: baseline ruleset policy grep +
  ghost-hunter service state, rule count, and WARP table checks
- **Listeners** -- ghost-hunter per-line TCP/UDP analysis with process
  extraction, replacing baseline raw `ss` dump
- **Kernel taint** -- ghost-hunter known-values array (accepts 0 and 4)
- **Secure Boot** -- ghost-hunter implementation
- **Namespaces** -- ghost-hunter threshold-based checks with snap/Electron filtering
- **Promiscuous mode** -- ghost-hunter
- **UID 0** -- ghost-hunter (/etc/passwd direct check)
- **Cron/persistence** -- ghost-hunter per-job analysis with allowlist support
- **dpkg verify** -- ghost-hunter (excludes conffile deviations)
- **chkrootkit** -- ghost-hunter multi-stage filtering with BPFDoor/chrony validation
- **rkhunter** -- ghost-hunter (--report-warnings-only + false-positive filter)
- **AIDE** -- ghost-hunter (journal-based, timer health check)
- **Time/NTS** -- ghost-hunter (parsed NTS authdata, time offset)
- **USB** -- ghost-hunter (allow/block device counts)
- **Process binary integrity** -- ghost-hunter (deleted exe + missing binary
  checks), extended with baseline `lsof +L1`
- **Accounts** -- ghost-hunter (login-capable + password-hash enumeration),
  plus baseline authorized_keys scan

### Added

- **LUKS / full-disk encryption** -- checks for LUKS volumes and active
  dm-crypt mappings; FAIL if no encryption found
- **EFI boot entries** -- lists entries via efibootmgr, flags paths not
  matching known OS/firmware bootloaders
- **/etc/ld.so.preload** -- checks for persistent file-based LD_PRELOAD
  entries (complements per-process environment scan)
- **/etc/modules-load.d** -- flags unrecognized kernel module auto-load configs
- **/etc/systemd/system** -- detects non-stock systemd units (skips symlinks
  into /usr/lib/systemd and known operator-installed services)
- **~/.config/autostart** -- scans all users for unrecognized XDG autostart entries
- **--baseline mode** -- runs infrastructure/hardening checks only (sections 1-10)
- **--threat mode** -- runs IOC/threat checks only (sections 11-20)
- **--show-config flag** -- raw config file dumps require this flag
- **--active-tests flag** -- WARP restart test requires this flag
- **WARP local DNS allowlist** -- 127.0.2.2 and 127.0.2.3 recognized as
  WARP DNS forwarder addresses, not flagged as non-loopback listeners

### Removed

- **Raw config file dumps by default** -- nftables.conf, warp-svc unit file,
  and NetworkManager DNS config require `--show-config`
- **WARP restart as default behavior** -- requires `--active-tests`
- **Raw `ip route` / `ip rule` / `resolvectl status` dumps** -- replaced with
  targeted checks (default route summary, DNS-over-TLS, Wi-Fi DNS pinning)
- **Raw `ss -tulpn` dump** -- replaced with per-line analysis reporting only
  unrecognized listeners
- **Raw sysctl value dump** -- all 14 keys checked but only PASS/WARN
  reported per key
- **Captive-portal script source dump** -- removed; status check retained
- **Raw lsns/lsmod/modinfo dumps** -- replaced with structured checks
- **Redundant service checks** -- services checked once
- **Scheduled-checks footer** -- removed from summary

### Reclassified

- **memfd_create deleted binaries** -- Firefox and Electron use memfd_create
  for anonymous shared memory; these appear as `(deleted)` in /proc. Filtered
  by default; non-memfd deleted executables remain flagged.
- **Wayland/Mutter /dev/shm objects** -- compositor shared-memory segments
  filtered from /dev/shm executable-file checks
- **Firefox IPC /dev/shm** -- Firefox shared-memory objects filtered
- **Chromium/Electron /dev/shm** -- `.org.chromium.` and `.org.electron.`
  shared-memory patterns filtered; listeners, deleted executables, and
  LD_PRELOAD findings from Electron applications remain reported
- **Snap mount namespaces** -- threshold set to 50; network/PID threshold is 25
- **Electron app namespaces** -- added to known-namespace-process pattern
  to prevent unrecognized-count inflation
- **WARP DNS on 127.0.2.2/127.0.2.3** -- added to built-in listener allowlist
- **avahi-daemon** -- mDNS listener filtered from non-loopback warnings
- **dpkg --verify conffile changes** -- excluded (configuration changes expected)
- **chkrootkit ifpromisc/sniffer** -- filtered (promiscuous mode checked independently)
- **chkrootkit chklastlog/z2** -- filtered (systemd journal serves as audit trail)
- **BPFDoor false positive** -- validated per-PID; suppressed only when triggered
  by chronyd
