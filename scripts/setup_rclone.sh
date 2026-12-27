#!/usr/bin/env bash
# rclone をユーザー領域に導入 (aarch64/x86_64 自動判定)。sudo不要。
set -euo pipefail
ARCH=$(uname -m)
case "$ARCH" in
  aarch64|arm64) RARCH=arm64 ;;
  x86_64) RARCH=amd64 ;;
  *) echo "unsupported arch: $ARCH" >&2; exit 1 ;;
esac
mkdir -p "$HOME/.local/bin"
cd "$(mktemp -d)"
curl -fsSLO "https://downloads.rclone.org/rclone-current-linux-${RARCH}.zip"
unzip -q "rclone-current-linux-${RARCH}.zip"
cp "rclone-"*"-linux-${RARCH}/rclone" "$HOME/.local/bin/"
chmod +x "$HOME/.local/bin/rclone"
echo "installed: $("$HOME/.local/bin/rclone" version | head -1)"
