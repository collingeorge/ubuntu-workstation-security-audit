# workstation-security-audit

Read-only security audit script for Ubuntu 24.04 LTS workstations. Performs
infrastructure hardening verification, indicator-of-compromise triage, and
persistence checks. Intended for single-user desktop systems.

## Scope

The script evaluates a workstation's configuration against expected hardening
baselines and checks for common indicators of compromise. It does not provide
enterprise endpoint detection and response, formal compliance attestation, or
assurance of system integrity. See
[docs/known-limitations.md](docs/known-limitations.md) for documented
capability boundaries.

## Supported environment

- Ubuntu 24.04 LTS (may function on other Debian derivatives with configuration adjustments)
- Single-user desktop workstations
- Root privileges (`sudo`)
- Optional: Cloudflare WARP, nftables, chrony/NTS, USBGuard, AIDE, chkrootkit, rkhunter

## Installation

```bash
git clone <repo-url> && cd workstation-security-audit
sudo install/install.sh
```

The installer places:
- `/usr/local/bin/workstation-security-audit` (script binary)
- `/etc/workstation-security-audit.conf` (example config; existing files are not overwritten)
- `/etc/workstation-security-audit.allow` (empty allowlist; existing files are not overwritten)

## Usage

```bash
sudo workstation-security-audit                 # full audit (default)
sudo workstation-security-audit --baseline      # infrastructure and configuration checks only
sudo workstation-security-audit --threat        # IOC triage and threat checks only
sudo workstation-security-audit --config /path  # load config from specified path
sudo workstation-security-audit --log /var/log/wsa.log
sudo workstation-security-audit --verbose       # expand summarized findings
sudo workstation-security-audit --active-tests  # enable service restarts
sudo workstation-security-audit --show-config   # print raw config files
sudo workstation-security-audit --json          # append JSON summary
sudo workstation-security-audit --version       # print version
```

## Modes

| Flag | Sections | Description |
|------|----------|-------------|
| `--baseline` | 1-10 | Infrastructure, hardening, and service health checks |
| `--threat` | 11-20 | IOC triage, persistence, and integrity checks |
| `--full` | 1-20 | All checks (default) |

## Check coverage

### Baseline checks (sections 1-10)

| # | Section | Checks |
|---|---------|--------|
| 1 | Boot / core services | nftables, NetworkManager, resolved, WARP (optional), chrony, USBGuard |
| 2 | LUKS / full-disk encryption | LUKS volumes, dm-crypt mappings, root encryption status |
| 3 | EFI boot entries | Entry count, recognized and unrecognized boot paths |
| 4 | Kernel integrity | Taint flags, Secure Boot, unsigned modules, kexec_load |
| 5 | Sysctl hardening | 14 network hardening keys (forwarding, redirects, source routing) |
| 6 | WARP / routing / resolver | Tunnel status, Cloudflare trace, DNS-over-TLS, Wi-Fi DNS pinning |
| 7 | Firewall policy | nftables active, input/forward drop policy, rule count |
| 8 | Listeners / exposure | Non-loopback TCP/UDP listeners, promiscuous mode, packet capture |
| 9 | Time / NTS | Chrony status, NTS authentication, system time offset |
| 10 | USB device control | USBGuard status and device counts |

### Threat checks (sections 11-20)

| # | Section | Checks |
|---|---------|--------|
| 11 | Hidden processes | ps vs /proc PID comparison |
| 12 | Binary integrity | Deleted executables, missing binaries, deleted files held open |
| 13 | LD_PRELOAD | Per-process LD_PRELOAD and /etc/ld.so.preload |
| 14 | Filesystem integrity | Recent SUID/SGID changes, world-writable files, immutable files, /dev/shm |
| 15 | Persistence | /etc/modules-load.d, /etc/systemd/system, autostart, user units, rc.local |
| 16 | Accounts / auth | UID 0 accounts, login shells, password hashes, SSH keys, cron |
| 17 | Namespaces | Network, PID, and mount namespace counts with snap/browser filtering |
| 18 | Package integrity | dpkg --verify (non-conffile deviations) |
| 19 | AIDE integrity | Timer status and recent journal entries |
| 20 | Rootkit scanners | chkrootkit and rkhunter with false-positive filtering |

### Active tests (section 21, opt-in)

| # | Section | Requires |
|---|---------|----------|
| 21 | WARP restart and verification | `--active-tests` |

## Exclusions

The script does not check:

- Container or VM internals
- eBPF program enumeration
- Firmware contents beyond EFI boot entries
- Memory-resident fileless malware
- Encrypted file contents
- Network traffic content or IDS signatures
- Application-level vulnerabilities
- Browser extension security

## Configuration

The script loads configuration in the following order (later sources override earlier):

1. Built-in defaults (Ubuntu 24.04 baseline)
2. `/etc/workstation-security-audit.conf` (if present)
3. `--config /path/to/file` (CLI override)

See [config/workstation-security-audit.conf.example](config/workstation-security-audit.conf.example)
for all available variables. See [docs/tuning-guide.md](docs/tuning-guide.md) for
per-section tuning procedures.

## Allowlist

The file `/etc/workstation-security-audit.allow` suppresses specific findings
by key. One entry per line. Comments (`#`) and blank lines are ignored.
Format: `category:identifier`.

```
listener:tcp:cups-browsed
deleted-exe:firefox
cron.d:certbot
systemd-system:my-timer.timer
autostart:my-app.desktop
shm:wayland-cursor-shared-1234
immutable:/etc/resolv.conf
```

See [docs/tuning-guide.md](docs/tuning-guide.md) for the complete list of allowlist categories.

## Expected benign findings

On a default Ubuntu 24.04 desktop installation, the following findings are
expected and are handled by built-in filtering:

| Finding | Classification | Rationale |
|---------|---------------|-----------|
| Kernel taint = 4 | PASS | Out-of-tree module (iwlwifi firmware) |
| Unsigned modules: iwlwifi, i915 | PASS | Intel drivers lack kernel sig_id |
| OEM EFI entries (SurfaceFrontPage, Dell, etc.) | INFO | Vendor firmware utility entries |
| LD_PRELOAD: bindtextdomain.so, libmozsandbox.so | PASS | Snap and Firefox sandbox libraries |
| Deleted binaries: /memfd: paths | PASS | Firefox/Electron memfd_create IPC |
| Deleted files: memfd/shm/font-cache/Claude/.chromium | PASS | Browser, compositor, and tool IPC artifacts |
| /dev/shm: mutter/wayland/firefox | PASS | Compositor and browser shared-memory segments |
| Mount namespaces > 20 | PASS | Snap confinement namespaces |
| Network namespaces from snap/browser | PASS | Browser and Electron sandbox namespaces |
| WARP listeners on 127.0.2.x | PASS | Cloudflare WARP local DNS forwarder |
| BPFDoor chkrootkit hit from chronyd | PASS | Chrony BPF socket filter triggers false positive |
| chkrootkit ifpromisc/sniffer/chklastlog | PASS | Known false positives on current Ubuntu |
| rkhunter /dev/shm compositor objects | PASS | Filtered from rkhunter output |
| rkhunter baseline drift (inode/version changes) | filtered | Expected after package upgrades |
| Standard GNOME autostart entries | PASS | gnome-keyring, tracker, etc. |
| /etc/cron.d: e2scrub_all, sysstat | PASS | Ubuntu default cron jobs |
| Packaged systemd units (snap, apt, etc.) | PASS | Counted, not individually reported |
| rkhunter hostname mismatch | WARN | Resolve with `sudo rkhunter --propupd` |
| rkhunter/chkrootkit residual findings | WARN (count) | Expand with `--verbose` |
| Local hardening units | WARN (summarized) | Expected; listed for operator review |

## Exit codes

| Code | Meaning |
|------|---------|
| 0 | No warnings or failures |
| 1 | Warnings present |
| 2 | Failures detected (or usage error) |

## Read-only behavior

The script does not modify system state by default. The only state-changing
operation (restarting warp-svc) requires the `--active-tests` flag.

## Requirements

- Ubuntu 24.04 LTS
- Root privileges (`sudo`)
- Required: `systemctl`, `ss`, `ip`, `lsns`, `dpkg`, `sysctl`, `lsblk`
- Optional: `warp-cli`, `nft`, `chronyc`, `mokutil`, `efibootmgr`, `usbguard`,
  `chkrootkit`, `rkhunter`, `aide`, `cryptsetup`, `curl`, `lsof`, `iw`

## Additional documentation

- [docs/known-limitations.md](docs/known-limitations.md) -- capability boundaries and visibility gaps
- [docs/tuning-guide.md](docs/tuning-guide.md) -- configuration and allowlist tuning procedures

## License

MIT. See [LICENSE](LICENSE).
