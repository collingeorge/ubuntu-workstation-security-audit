#!/usr/bin/env bash
# =============================================================================
# workstation-security-audit installer
# =============================================================================
# Installs the audit script and example configuration to standard locations.
# Will NOT overwrite an existing /etc/workstation-security-audit.conf.
#
# Usage: sudo ./install/install.sh
# =============================================================================

set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

INSTALL_BIN="/usr/local/bin/workstation-security-audit"
INSTALL_CONF="/etc/workstation-security-audit.conf"
INSTALL_ALLOW="/etc/workstation-security-audit.allow"

SOURCE_SCRIPT="${SCRIPT_DIR}/workstation-security-audit"
SOURCE_CONF="${SCRIPT_DIR}/config/workstation-security-audit.conf.example"

if [[ "$(id -u)" -ne 0 ]]; then
    echo "[!] Run as root: sudo $0" >&2
    exit 1
fi

if [[ ! -f "$SOURCE_SCRIPT" ]]; then
    echo "[!] Source script not found: $SOURCE_SCRIPT" >&2
    exit 1
fi

# Install the script
echo "[*] Installing $INSTALL_BIN"
install -m 0755 "$SOURCE_SCRIPT" "$INSTALL_BIN"

# Install example config (never overwrite existing)
if [[ -f "$INSTALL_CONF" ]]; then
    echo "[*] Config exists, not overwriting: $INSTALL_CONF"
    echo "    New example available at: ${SOURCE_CONF}"
else
    echo "[*] Installing example config: $INSTALL_CONF"
    install -m 0644 "$SOURCE_CONF" "$INSTALL_CONF"
fi

# Create empty allowlist if absent
if [[ ! -f "$INSTALL_ALLOW" ]]; then
    echo "[*] Creating empty allowlist: $INSTALL_ALLOW"
    cat > "$INSTALL_ALLOW" <<'EOF'
# workstation-security-audit allowlist
# One entry per line. Format: category:identifier
# See docs/tuning-guide.md for available categories.
#
# Examples:
# listener:tcp:cups-browsed
# deleted-exe:firefox
# cron.d:certbot
# systemd-system:my-timer.timer
EOF
    chmod 0644 "$INSTALL_ALLOW"
else
    echo "[*] Allowlist exists, not overwriting: $INSTALL_ALLOW"
fi

echo
echo "[+] Installation complete."
echo "    Script:    $INSTALL_BIN"
echo "    Config:    $INSTALL_CONF"
echo "    Allowlist: $INSTALL_ALLOW"
echo
echo "    Edit $INSTALL_CONF to configure for this environment."
