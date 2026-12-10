# 把 BSP 预编译内核包装成 NixOS 可用的 kernelPackages。
#
# 约束：
# - modDirVersion 必须等于 BSP 的 KERNEL_RELEASE；
# - 提供 out/modules/dev 三个输出；
# - features 属性让 NixOS 跳过 requiredKernelConfig 断言；
# - 不支持外部内核模块（dev 输出为空）。
{ config, lib, pkgs, bsp, bspOpts, ... }:
let
  version = bspOpts.kver;
  release = bspOpts.kernelRelease;

  prebuilt = lib.makeOverridable
    ({ features ? {}, ... }:
      pkgs.stdenv.mkDerivation {
        pname = "linux-r3s-prebuilt";
        inherit version;
        dontUnpack = true;
        # 预编译的 aarch64 Image/.ko 不要被 fixup 阶段的 strip/patchelf 改写。
        dontStrip = true;
        dontPatchELF = true;
        outputs = [ "out" "modules" "dev" ];

        installPhase = ''
          mkdir -p $out $modules/lib/modules $dev
          cp ${bsp}/boot/vmlinuz-${release} $out/Image
          cp ${bsp}/boot/System.map-${release} $out/System.map
          cp ${bsp}/boot/config-${release} $out/.config
          cp -a ${bsp}/lib/modules/${release} $modules/lib/modules/
        '';

        passthru = {
          inherit version features;
          modDirVersion = release;
          configfile = "${bsp}/boot/config-${release}";
          target = "Image";
          buildDTBs = true;
          isLTS = true;
          isZen = false;
          kernelOlder = v: lib.versionOlder version v;
          kernelAtLeast = v: lib.versionAtLeast version v;
          commonMakeFlags = [ ];
          stdenv = pkgs.stdenv;
        };
      })
    { };
in
{
  boot.kernelPackages = pkgs.linuxPackagesFor prebuilt;
  system.boot.loader.kernelFile = "Image";
}