# 无 initrd + appliance 镜像组装。
#
# NixOS 默认 generic-extlinux 生成器硬依赖 toplevel/initrd，因此这里：
# - boot.initrd.enable = false；
# - 用 boot.loader.external 接管 extlinux 写入；
# - cmdline 显式 root=PARTUUID + init=<toplevel>/init。
{ config, lib, pkgs, modulesPath, bsp, ... }:
let
  # sd-image.nix 使用 MBR，disk label-id = firmwarePartitionID（形如 0x2178694e）；
  # Linux 对 MBR 第 2 分区合成 PARTUUID = <8位hex>-02。
  rootPartuuid = "${lib.toLower (lib.removePrefix "0x" config.sdImage.firmwarePartitionID)}-02";

  writeBoot = pkgs.writeShellScript "r3s-extlinux" ''
    set -euo pipefail
    toplevel="$1"; target="$2"
    mkdir -p "$target/extlinux" "$target/nixos"
    kernel=$(readlink -f "$toplevel/kernel")
    dtbs=$(readlink -f "$toplevel/dtbs")
    kname=$(basename "$kernel")
    dname=$(basename "$dtbs")
    cp "$kernel" "$target/nixos/$kname"
    cp -r "$dtbs" "$target/nixos/$dname"
    extra=$(cat "$toplevel/kernel-params")
    cat > "$target/extlinux/extlinux.conf" <<EOF
TIMEOUT 10
DEFAULT nixos
LABEL nixos
  LINUX /boot/nixos/$kname
  FDT /boot/nixos/$dname/rockchip/rk3566-nanopi-r3s.dtb
  APPEND root=PARTUUID=${rootPartuuid} rw rootwait rootfstype=ext4 init=$toplevel/init $extra
EOF
  '';
in
{
  imports = [ (modulesPath + "/installer/sd-card/sd-image.nix") ];

  # 无 initrd：内核直接挂根并执行 stage-2。
  boot.initrd.enable = false;

  # 接管 bootloader；必须显式关闭依赖 initrd 的 generic-extlinux。
  boot.loader.grub.enable = false;
  boot.loader.generic-extlinux-compatible.enable = false;
  boot.loader.external.enable = true;
  boot.loader.external.installHook =
    pkgs.writeShellScript "r3s-install-boot" ''
      exec ${writeBoot} "$1" /boot
    '';

  # 根分区与 cmdline 保持一致；sd-image 默认 by-label，需要 mkForce 覆盖。
  fileSystems."/" = {
    device = lib.mkForce "/dev/disk/by-partuuid/${rootPartuuid}";
    options = [ "rw" ];
  };

  # appliance 模式
  system.stateVersion = "26.11";
  system.disableInstallerTools = true;
  networking.firewall.enable = false;
  users.mutableUsers = true;
  # appliance：不需要 nix daemon/GC/optimise；也避免把 python 等闭包带进来。
  nix.enable = false;
  # sd-image.nix 默认注册 nix store DB；禁用 nix 后不再需要，且会拉入 nix/icu4c/boost。
  systemd.services.register-nix-paths.enable = lib.mkForce false;
  # 路由不需要 nano / sudo；去掉可减少闭包（nano 还会拉入 file）。
  programs.nano.enable = false;
  security.sudo.enable = false;
  # 裁剪内核未启用 CONFIG_SECURITY；去掉 NixOS 默认的 lsm=landlock,yama,bpf。
  security.lsm = lib.mkForce [ ];
  services.journald.extraConfig = "Storage=volatile";
  # 禁 python 与 doc 输出；perl/hostname 的 man 输出由包 meta.outputsToInstall 带入，
# 属于 NixOS 自身闭包，无法在不改 NixOS activation 的前提下完全去除。
  system.forbiddenDependenciesRegexes = [ "python" "-doc$" ];

  sdImage = {
    compressImage = false;
    firmwarePartitionOffset = 16;
    firmwareSize = 8;
    populateFirmwareCommands = "";
    populateRootCommands = ''
      mkdir -p ./files/boot
      ${writeBoot} ${config.system.build.toplevel} ./files/boot
    '';
    postBuildCommands = ''
      dd if=${bsp}/bootloader/u-boot-rockchip.bin of=$img bs=512 seek=64 conv=notrunc
    '';
  };
}