{
  description = "framework - NixOS + niri + quickshell";

  inputs = {
    # Pinned to the revision this machine was installed from, so the first
    # `nixos-rebuild switch` is a small delta rather than a full world rebuild.
    # Bump with: nix flake update
    nixpkgs.url = "github:NixOS/nixpkgs/a5cc6f2c37bf518436dc8d1c288ccd0c43c2f4c4";

    # Must track the same release as nixpkgs above, or home-manager warns
    # about a version mismatch and can misbehave.
    home-manager = {
      url = "github:nix-community/home-manager/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { self, nixpkgs, home-manager, ... }:
    let
      system = "x86_64-linux";
    in
    {
      nixosConfigurations.framework = nixpkgs.lib.nixosSystem {
        inherit system;
        specialArgs = { inherit self; };
        modules = [
          ./hosts/framework/configuration.nix

          home-manager.nixosModules.home-manager
          {
            home-manager.useGlobalPkgs = true;
            home-manager.useUserPackages = true;
            # Existing hand-written dotfiles get moved aside instead of
            # aborting the build.
            home-manager.backupFileExtension = "hm-bak";
            home-manager.users.julian = import ./home/julian.nix;
          }
        ];
      };
    };
}
