# Tuning Guide

Procedures for configuring `workstation-security-audit` to suppress
environment-specific benign findings while retaining detection coverage.

## Configuration file

The script loads configuration in the following order (later sources override earlier):

1. Built-in defaults (inside the script)
2. `/etc/workstation-security-audit.conf` (system-wide)
3. Path given via `--config /path/to/file.conf` (CLI override)

Install the example configuration:

```bash
sudo cp config/workstation-security-audit.conf.example /etc/workstation-security-audit.conf
```

The installer (`sudo install/install.sh`) performs this step automatically
without overwriting existing files.

The configuration file is a bash script sourced after defaults are set. Only
the variables listed in the example configuration are intended to be modified.
Each variable is shown with its default value commented out. Uncomment and
modify only what requires change.

## Allowlist file

The allowlist (`/etc/workstation-security-audit.allow`) suppresses individual
findings by key. One entry per line. Comments (`#`) and blank lines are ignored.

Format: `category:identifier`

| Category | Identifier | Example |
|----------|-----------|---------|
| `listener:tcp:PROC` | Process name | `listener:tcp:cups-browsed` |
| `listener:udp:PROC` | Process name | `listener:udp:avahi-daemon` |
| `deleted-exe:PROC` | Process comm | `deleted-exe:firefox` |
| `ld_preload:PROC:LIB` | Process:library path | `ld_preload:snap-store:/usr/lib/libsomething.so` |
| `shm:NAME` | /dev/shm filename | `shm:wayland-cursor-shared-1234` |
| `unit:NAME` | User systemd service | `unit:my-custom.service` |
| `systemd-system:NAME` | /etc/systemd/system unit | `systemd-system:my-timer.timer` |
| `autostart:NAME` | .desktop filename | `autostart:my-app.desktop` |
| `modules-load:NAME` | modules-load.d filename | `modules-load:custom.conf` |
| `efi:ENTRY` | EFI Boot#### ID | `efi:Boot0005` |
| `cron:USER:JOB` | User crontab entry | `cron:alice:nightly-backup` |
| `cron.d:NAME` | /etc/cron.d filename | `cron.d:certbot` |
| `immutable:PATH` | File path | `immutable:/etc/resolv.conf` |

## Per-section tuning

### Section 1: Boot / core services

The script checks whether `nftables`, `warp-svc`, `NetworkManager`,
`systemd-resolved`, `chrony`/`chronyd`, and `usbguard` are active and enabled.
Set `WARP_REQUIRED=0` (the default) to classify absent WARP as INFO rather
than WARN.

### Section 3: EFI boot entries

EFI entries are classified in three tiers:

1. **Known OS/firmware** (`KNOWN_EFI_RE`): Silently passed (shimx64, grubx64,
   Windows Boot Manager, etc.).
2. **OEM firmware UI** (`EFI_OEM_FIRMWARE_RE`): Classified as INFO (vendor
   setup utilities, diagnostics, recovery tools).
3. **Unrecognized**: Classified as WARN.

Add vendor-specific entries to `EFI_OEM_FIRMWARE_RE` or `KNOWN_EFI_RE` in
the configuration file as needed.

### Section 6: WARP / routing / resolver

Set `WIFI_DEV` if auto-detection selects the wrong interface. Set
`WIFI_PROFILE` to validate DNS pinning against a specific profile.

When WARP is not installed, WARP-related checks are skipped and reported as
INFO. The Wi-Fi DNS pinning check is skipped when no wireless profile is active.

### Section 8: Listeners / network exposure

Add benign listener process names to `LISTENER_BENIGN_PROCS_RE` or use
allowlist entries (`listener:tcp:process-name`).

### Section 12: Process binary integrity -- deleted files held open

The `LSOF_BENIGN_RE` variable controls which deleted-file patterns are
filtered from `lsof +L1` output. Built-in patterns cover:

- `memfd:` -- browser and Electron IPC shared memory
- `/dev/shm/` -- compositor and browser shared-memory segments
- `.cache/fontconfig/` -- font cache rebuilds
- `ShmemFD`, `i915` -- GPU shared memory
- `gvfs-metadata` -- GNOME virtual filesystem metadata
- `dconf-service` -- GNOME settings daemon
- `/tmp/#NNN (deleted)` -- anonymous tmpfiles from terminal emulators
- `pipewire`, `wireplumber`, `pulse-shm` -- audio subsystem
- `.nv/GLCache` -- NVIDIA GL shader cache
- `.claude/` -- Claude Code configuration and cache
- `/tmp/.org.chromium.*`, `/tmp/.com.google.Chrome` -- Chromium/Chrome temporary IPC
- `/tmp/.org.electron.*` -- Electron application temporary artifacts
- `LC_`, `LSOF_` -- locale data and lsof internals

Add patterns to this variable conservatively. Broad suppression of `/tmp/` or
`/home/` paths reduces detection capability. Specify process names or file
paths with sufficient specificity to avoid masking indicators.

### Section 14: Filesystem integrity -- immutable files

Set `KNOWN_IMMUTABLE_RE` to suppress warnings for intentionally immutable
files (e.g., `/etc/resolv.conf`).

### Section 15: Persistence -- systemd units

**Packaged units** (`KNOWN_PACKAGED_UNITS_RE`): Matched units are counted
silently. The default regex covers standard Ubuntu and snap infrastructure.

**Local hardening units** (`KNOWN_LOCAL_UNITS_RE`): Matched units are
reported as a single summarized WARN with a count. Set this regex to match
operator-installed units. Details are shown with `--verbose` or `--show-config`.

**Unrecognized units**: Reported as individual WARNs.

### Section 16: Accounts / auth / cron

**User crontabs**: By default, user cron jobs not in the allowlist are
classified as WARN. Set `KNOWN_USER_CRON_RE` to reclassify expected jobs
as INFO:

```bash
KNOWN_USER_CRON_RE='(nightly-backup|weekly-report)'
```

Individual entries can also be suppressed via allowlist: `cron:username:job-content`.

**/etc/cron.d**: The `KNOWN_CROND` array lists recognized entries. Add
operator-installed cron.d files as needed:

```bash
KNOWN_CROND=("e2scrub_all" "sysstat" "popularity-contest" "anacron" ".placeholder" "my-audit-job" "certbot")
```

### Section 17: Namespaces

Add process name patterns for applications that create network namespaces
(Electron applications, browsers, container tools) to `KNOWN_NS_PROCS_RE`.

### Section 20: Rootkit scanners

By default, rootkit scanner findings are reported as a count (e.g.,
"rkhunter: 3 finding(s) after filtering"). Use `--verbose` to display
individual findings.

Built-in filters suppress: /dev/shm compositor objects, hostname baseline
mismatches (reported separately), replaced commands, inode and version
changes, hidden directory false positives, and SSH configuration drift.

`RKHUNTER_FILTER_RE` and `CHKROOTKIT_FILTER_RE` accept additional regex
patterns for site-specific suppression.

## Verbosity flags

| Flag | Effect |
|------|--------|
| `--verbose` | Expand summarized findings (local units, rootkit scanner detail) |
| `--show-config` | Print raw config files and detailed breakdowns |
| `--json` | Append machine-readable summary |

## Recommended procedure

1. Run a full audit: `sudo workstation-security-audit`
2. Review each warning:
   - Findings requiring remediation: address the underlying issue.
   - Findings expected for the environment: add to configuration or allowlist.
3. Re-run and confirm suppression.
4. Schedule periodic execution via cron or systemd timer.
