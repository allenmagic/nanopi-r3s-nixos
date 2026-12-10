# 首启注入运行期密钥（密码哈希、SSH 公钥、服务配置）。
# 密钥文件由镜像阶段写入 /boot/router-secrets/，不进入 Nix store。
{ pkgs, ... }:
let
  apply = pkgs.writeShellScript "router-secrets" ''
    set -eu
    S=/boot/router-secrets

    if [ -f "$S/root.hash" ]; then
      ${pkgs.shadow}/bin/usermod -p "$(cat "$S/root.hash")" root
    fi

    if [ -f "$S/authorized_keys" ]; then
      ${pkgs.coreutils}/bin/install -d -m 0700 /root/.ssh
      ${pkgs.coreutils}/bin/install -m 0600 "$S/authorized_keys" /root/.ssh/authorized_keys
    fi

    if [ -f "$S/sing-box.json" ]; then
      ${pkgs.coreutils}/bin/install -d -m 0700 /etc/sing-box
      ${pkgs.coreutils}/bin/install -m 0600 "$S/sing-box.json" /etc/sing-box/config.json
    fi

    if [ -f "$S/cloudflared-token" ]; then
      ${pkgs.coreutils}/bin/install -d -m 0700 /etc/cloudflared
      ${pkgs.coreutils}/bin/install -m 0600 "$S/cloudflared-token" /etc/cloudflared/token
    fi
  '';
in
{
  systemd.services.router-secrets = {
    description = "Apply router secrets from /boot/router-secrets";
    wantedBy = [ "multi-user.target" ];
    before = [ "sshd.service" "sing-box.service" ];
    after = [ "systemd-sysusers.service" "local-fs.target" ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      ExecStart = apply;
    };
  };
}