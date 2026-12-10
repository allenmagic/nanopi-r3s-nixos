# nanopi-r3s-nixos

NanoPi R3S（RK3566，aarch64）NixOS SD 镜像构建仓库。

- 内核、内核模块、DTB、U-Boot 全部来自 `arm64-mainline-bsp` 的 `minimal-nixos` 资产；
- 不依赖 `nanopi-r3s-rootfs` / `nanopi-r3s-img`；
- 无 initrd、CI 构建、整卡烧录，不支持运行时 `nixos-rebuild switch`；
- nixpkgs 锁定 stable（26.11），由 `flake.lock` 固定。

## 构建

```bash
# 本地验证：用已解包的 BSP 目录
R3S_BSP_PATH=/path/to/output/friendlyelec-nanopi-r3s-minimal-nixos-6.18.67 \
  nix --impure build .#r3s-base

# 正常构建：使用 nix/bsp-options.nix 中的 Release URL + hash
nix build .#r3s-base
```

产物：

```text
result/sd-image/<name>.img
```

## 配置

- `nix/bsp-options.nix`：BSP release / kver / hash；
- `nix/prebuilt-kernel.nix`：预编译内核包装；
- `nix/board.nix`：DTB、串口、固件；
- `nix/sd-image.nix`：无 initrd、`boot.loader.external`、U-Boot 写入；
- `nix/packages.nix`：显式程序清单；
- `nix/modules/`：base / sing-box / l3 / yunshu。

## 密钥

镜像构建后、发布前挂载镜像并写入 `scripts/inject-secrets.sh`，文件落在根分区
`/boot/router-secrets/`，首启由 `router-secrets.service` 应用到 `/etc` 与
`/root/.ssh`。不要把密钥写入 Nix store。

## 运行时约定

- 无 initrd，`boot.loader.external` 自定义 extlinux；
- `nix.enable = false`、`system.disableInstallerTools = true`，不支持设备上 `nixos-rebuild`；
- 系统更新方式为 CI 重建镜像后整卡烧录。

## 镜像大小

当前实测（aarch64，qemu 构建）：

| 模式 | 未压缩 | gzip -9 |
| :--- | ---: | ---: |
| base / yunshu | ~610 MiB | ~161 MiB |
| sing-box / l3 | ~818 MiB | — |

已做的闭包裁剪：

- 关闭 sd-image 的 `register-nix-paths`（去掉了 nix / icu4c / boost 等约 230 MiB）；
- `programs.nano.enable = false`（连带去掉 `file`）；
- `security.sudo.enable = false`；
- `minimal.nix` + `forbiddenDependenciesRegexes = [ "python" "-doc$" ]`。

可选进一步裁剪（需权衡）：

- `hwdb.bin` ~13 MiB：`environment.etc."udev/hwdb.bin".enable = false`，可能影响 USB/CPE 的 hwdb 属性；
- `bashInteractive` ~9 MiB：改用 `pkgs.bash`，会失去部分交互体验；
- 完整 `util-linux` ~27 MiB：需关闭 `sdImage.expandOnBoot` 并改用 `util-linux-minimal`，失去首启自动扩分区；
- 固件 FAT 分区与启动间隙 ~11 MiB：把 `firmwareSize`/`firmwarePartitionOffset` 调小；
- `perlless` 可去 perl ~57 MiB，但会强制 systemd initrd + EROFS/overlay + userborn，与无 initrd 决策冲突，不建议。