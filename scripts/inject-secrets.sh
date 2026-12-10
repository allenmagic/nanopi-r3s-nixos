#!/usr/bin/env bash
# 在已生成的 raw 镜像上写入首启密钥；由 router-secrets.service 在首启应用。
#
# 用法:
#   sudo ROUTER_ROOT_PASSWORD=... ROUTER_SSH_AUTHORIZED_KEY=... \
#     scripts/inject-secrets.sh result/sd-image/*.img
#
# 写入位置: 根分区 /boot/router-secrets/（不进入 Nix store）。
# 依赖: losetup, mount（需要 root）；镜像根分区为第 2 分区（sd-image.nix MBR）。
set -euo pipefail

IMG="${1:?用法: inject-secrets.sh <image>}"
[ -f "$IMG" ] || { echo "镜像不存在: $IMG" >&2; exit 1; }

LOOP="$(losetup --find --show -P "$IMG")"
MNT="$(mktemp -d)"
cleanup() {
  mountpoint -q "$MNT" && umount "$MNT" || true
  losetup -d "$LOOP" || true
  rmdir "$MNT" || true
}
trap cleanup EXIT

mount "${LOOP}p2" "$MNT"
D="$MNT/boot/router-secrets"
install -d -m 0700 "$D"

if [ -n "${ROUTER_ROOT_PASSWORD:-}" ]; then
  openssl passwd -6 "$ROUTER_ROOT_PASSWORD" > "$D/root.hash"
  chmod 0600 "$D/root.hash"
fi

if [ -n "${ROUTER_SSH_AUTHORIZED_KEY:-}" ]; then
  printf '%s\n' "$ROUTER_SSH_AUTHORIZED_KEY" > "$D/authorized_keys"
  chmod 0600 "$D/authorized_keys"
fi

if [ -n "${SING_BOX_CONFIG:-}" ]; then
  printf '%s\n' "$SING_BOX_CONFIG" > "$D/sing-box.json"
  chmod 0600 "$D/sing-box.json"
fi

if [ -n "${ROUTER_CLOUDFLARED_TOKEN:-}" ]; then
  printf '%s\n' "$ROUTER_CLOUDFLARED_TOKEN" > "$D/cloudflared-token"
  chmod 0600 "$D/cloudflared-token"
fi

sync
echo "密钥已写入 $IMG:/boot/router-secrets（首启由 router-secrets.service 应用）"