# 获取 BSP 资产：本地目录/压缩包，或从 Release 下载。
{ pkgs, bspOpts }:
let
  src =
    if bspOpts.bspPath != null then
      builtins.path { path = bspOpts.bspPath; name = "r3s-bsp-src"; }
    else pkgs.fetchurl { inherit (bspOpts) url hash; };
in
pkgs.runCommand "r3s-bsp" { nativeBuildInputs = [ pkgs.zstd ]; } ''
  mkdir -p $out
  if [ -d ${toString src} ] && [ -f ${toString src}/BOARD_META.env ]; then
    cp -a ${toString src}/. $out/
  elif [ -f ${toString src}/BOARD_META.env ]; then
    cp -a ${toString src}/. $out/
  else
    tar --zstd -xf ${src} -C $out
  fi
  [ -f $out/BOARD_META.env ] || { echo "BSP 缺少 BOARD_META.env" >&2; exit 1; }
''