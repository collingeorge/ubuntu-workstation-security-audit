# Known Limitations

`workstation-security-audit` is a read-only, point-in-time triage tool for
Ubuntu 24.04 LTS workstations. This document describes its capability
boundaries.

## Exclusions

- The tool does not perform behavioral analysis, ML-based anomaly detection,
  or continuous monitoring. It is not equivalent to enterprise endpoint
  detection and response (EDR).
- The tool does not produce cryptographically signed output. Its results are
  informational and do not constitute formal attestation or compliance evidence.
- A clean audit result indicates no detected issues within the tool's check
  coverage. It does not establish the absence of compromise. Attackers
  operating below the tool's visibility (kernel rootkits, firmware implants,
  hardware-level attacks) are outside its detection capability.

## Visibility gaps

| Area | Limitation |
|------|-----------|
| Kernel-level rootkits | If the kernel is compromised, /proc data may be fabricated. The ps-vs-/proc comparison provides partial detection but is not sufficient against kernel-level concealment. |
| Firmware/UEFI implants | The script checks EFI boot entries and Secure Boot state but does not inspect firmware contents or detect sub-OS implants. |
| Memory-resident malware | Malware that operates entirely in memory without touching disk is not detected by filesystem checks, dpkg --verify, or AIDE. |
| Container/VM internals | The script audits the host only. It does not inspect container or VM guest state. |
| Encrypted payloads | Encrypted files on disk are opaque to integrity checks. |
| Timing | The script executes at a single point in time. Transient processes, connections, or files may not be present during execution. |
| eBPF programs | The script does not enumerate loaded eBPF programs, which may be used for persistence or data exfiltration. |
| Snap internals | Snap confinement namespaces are counted but not inspected. A compromised snap application may not produce detectable indicators at the host level. |

## False positives

Built-in filtering addresses common benign findings on Ubuntu 24.04 desktop
systems (snap namespaces, memfd IPC, compositor shared memory, Intel wireless
firmware). Some environments will produce additional benign warnings.
See [tuning-guide.md](tuning-guide.md) for suppression procedures.

## False negatives

All checks in this tool can be evaded by an attacker with sufficient
privilege. The rootkit scanner checks (chkrootkit, rkhunter) are
signature-based and may not detect novel techniques. The process-hiding
check depends on /proc consistency, which a kernel rootkit can subvert.

## Tested scope

This tool is developed and tested on single-user Ubuntu 24.04 LTS desktop
workstations. It has not been validated on:

- Server deployments (assumes GUI environment)
- Multi-user systems (assumes single-user /home)
- Non-Debian distributions
- WSL or containerized Ubuntu
- Ubuntu versions other than 24.04 LTS

Results outside this scope are undefined.

## Pattern currency

The known-benign pattern lists (packaged systemd units, autostart entries, EFI
entries) reflect the state of Ubuntu 24.04 LTS as of mid-2025. Package updates,
desktop environment changes, or kernel updates may introduce new benign patterns
that require configuration updates.
