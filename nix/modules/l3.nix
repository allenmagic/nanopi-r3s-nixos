# l3：sing-box 只做 DNS/endpoint，数据面由内核 Fake-IP 路由 + nftables SNAT。
{ ... }:
{
  # settings 留空，服务从 /etc/sing-box/config.json 读取镜像阶段注入的配置。
  services.sing-box.enable = true;
  environment.etc."sing-box/README".text = ''
    l3 模式：sing-box 配置与 yunshu 分流域名清单一并由镜像阶段注入。
  '';
}