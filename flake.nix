{
  description = "Shows whether iroh-proxy is direct, on the relay or down";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { self, nixpkgs }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
      packages = self.packages.${system};
    in
    {
      packages.${system} = {
        blood = pkgs.callPackage ./nix/blood.nix { };
        toolchain = pkgs.callPackage ./nix/toolchain.nix { };
        default = pkgs.callPackage ./nix/package.nix { inherit (packages) blood toolchain; };
      };

      homeModules.default = import ./nix/home-module.nix { inherit self; };

      devShells.${system}.default = pkgs.mkShellNoCC {
        packages = [
          packages.blood
          packages.toolchain
        ];
        BLOOD_CC = "${packages.toolchain}/bin/clang";
        # wgpu-native loads the Vulkan loader by name.
        LD_LIBRARY_PATH = "${pkgs.vulkan-loader}/lib";
      };
    };
}
