# 显式程序清单：等价于其他 distro 的 package.list。
# 只放需要的程序；文档/perl/python 等由 minimal profile + forbiddenDependenciesRegexes 裁剪。
{ pkgs, ... }:
{
  environment.systemPackages = with pkgs; [
    bash
    coreutils
    curl
    dnsmasq
    nftables
    openssh
    iproute2
    iputils
    procps
    kmod
    util-linux
    e2fsprogs
    tcpdump
    btop
  ];
}