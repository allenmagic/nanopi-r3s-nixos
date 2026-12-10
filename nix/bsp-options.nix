# BSP 版本与资产位置（显式钉死，升级时产生可审查的提交）。
#
# 本地验证可以设置 R3S_BSP_PATH 指向已解包目录或 tar.zst（需配合 nix --impure）；
# CI 使用 fetchurl + hash 从 BSP Release 下载。
rec {
  board = "friendlyelec-nanopi-r3s";
  mode = "minimal-nixos";
  kver = "6.18.67";
  kernelRelease = "6.18.67-friendlyelec-nanopi-r3s-minimal-nixos";

  # BSP Release tag，例如 build-20261209；升级时同步更新 hash。
  release = "build-20261209";

  url = "https://github.com/allenmagic/arm64-mainline-bsp/releases/download/"
    + "${release}/${board}-${mode}-${kver}.tar.zst";

  # 本地当前构建产物的 SHA256（SRI）。CI 发布新资产后必须更新。
  hash = "sha256-QIy09tI0IBE9Tw4uWU6Ulfl2Eg+3m4wELrF4zr77ybA=";

  # 本地覆盖：R3S_BSP_PATH=/path/to/output/<bsp-dir>（目录）或 .tar.zst
  bspPath = let
    p = builtins.getEnv "R3S_BSP_PATH";
  in
    if p == "" then null else p;
}