# sing-box：在 base 之上安装 sing-box。
# 具体路由配置由后续模块/密钥注入提供，避免把密钥写进 Nix store。
{ ... }:
{
  # settings 留空，服务从 /etc/sing-box/config.json 读取镜像阶段注入的配置。
  services.sing-box.enable = true;
  environment.etc."sing-box/README".text = ''
    sing-box 配置由镜像阶段注入到 /etc/sing-box/config.json。
  '';
}