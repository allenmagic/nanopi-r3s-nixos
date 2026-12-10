# base：WAN/LAN、转发、nftables、dnsmasq(DHCP+DNS)、SSH。
{ config, ... }:
{
  networking.useNetworkd = true;

  systemd.network.networks."10-wan" = {
    matchConfig.Name = "eth0";
    networkConfig.DHCP = "yes";
  };

  systemd.network.networks."20-lan" = {
    matchConfig.Name = "eth1";
    address = [ "192.168.8.1/24" ];
  };

  boot.kernel.sysctl = {
    "net.ipv4.ip_forward" = 1;
    "net.ipv6.conf.all.forwarding" = 0;
  };

  services.dnsmasq = {
    enable = true;
    settings = {
      interface = "eth1";
      "bind-interfaces" = true;
      "dhcp-range" = [ "192.168.8.100,192.168.8.200,255.255.255.0,12h" ];
      "dhcp-option" = [ "3,192.168.8.1" "6,192.168.8.1" ];
      server = [ "223.5.5.5" "119.29.29.29" ];
    };
  };

  networking.nftables.enable = true;
  networking.nftables.ruleset = ''
    table inet router {
      chain forward {
        type filter hook forward priority 0; policy accept;
      }
      chain postrouting {
        type nat hook postrouting priority 100;
        oifname "eth0" masquerade;
      }
    }
  '';
}