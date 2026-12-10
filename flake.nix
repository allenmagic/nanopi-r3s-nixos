{
  description = "NanoPi R3S NixOS SD image (BSP kernel/DTB/U-Boot)";

  # 锁 stable；精确 commit 由 flake.lock 固定。
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";

  outputs = { self, nixpkgs }:
    let
      system = "aarch64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
      bspOpts = import ./nix/bsp-options.nix;
      bsp = import ./nix/bsp.nix { inherit pkgs bspOpts; };

      mk = infra:
        nixpkgs.lib.nixosSystem {
          inherit system;
          specialArgs = { inherit bsp bspOpts; };
          modules = [
            # 官方最小化 profile：关文档、defaultPackages=[]、关 command-not-found 等
            "${nixpkgs}/nixos/modules/profiles/minimal.nix"
            ./nix/prebuilt-kernel.nix
            ./nix/board.nix
            ./nix/sd-image.nix
            ./nix/packages.nix
            ./nix/users.nix
            ./nix/router-secrets.nix
            ./nix/modules/base.nix
          ] ++ (if infra == "base" then [ ] else [ (./nix/modules + "/${infra}.nix") ]);
        };
    in
    let
      configs = {
        r3s-base = mk "base";
        r3s-sing-box = mk "sing-box";
        r3s-l3 = mk "l3";
        r3s-yunshu = mk "yunshu";
      };
      images = nixpkgs.lib.mapAttrs (_: c: c.config.system.build.sdImage) configs;
    in {
      nixosConfigurations = configs;
      inherit (images) r3s-base r3s-sing-box r3s-l3 r3s-yunshu;
      packages.${system} = images;
    };
}