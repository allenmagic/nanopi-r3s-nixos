# 板级配置：DTB、串口参数、固件。
{ lib, pkgs, bsp, ... }:
{
  # DTB 由 BSP 维护（已应用 display/gpu/vpu/audio overlay），NixOS 只做过滤。
  hardware.deviceTree = {
    enable = true;
    name = "rockchip/rk3566-nanopi-r3s.dtb";
    dtbSource = "${bsp}/boot/dtbs";
    filter = "rk3566-nanopi-r3s.dtb";
    overlays = [ ];
  };

  boot.kernelParams = [
    "console=ttyS2,1500000"
    "net.ifnames=0"
  ];

  # sd-image.nix 默认打开全硬件模块；裁剪内核没有这些，显式关闭。
  hardware.enableAllHardware = lib.mkForce false;

  # R8169 需要的固件，只放这一小块。
  hardware.firmware = [
    (pkgs.runCommand "r3s-firmware" { } ''
      mkdir -p $out/lib/firmware/rtl_nic
      cp ${bsp}/lib/firmware/rtl_nic/rtl8168h-2.fw $out/lib/firmware/rtl_nic/
    '')
  ];
}