# yunshu：dnsmasq 域名分流 + Hairpin SNAT，不在本机跑代理进程。
{ ... }:
{
  environment.etc."dnsmasq.d/README".text = ''
    yunshu 分流域名配置由镜像阶段注入（gen-vpn-domains 生成）。
  '';
}