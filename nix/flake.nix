{
  description = "Evil Space Dotfiles – NixOS + Home Manager scaffold (no config edits)";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    home-manager.url = "github:nix-community/home-manager";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs = { self, nixpkgs, home-manager }:
    let
      # Adjust defaults here if your username/hostname differs
      userName = "martin";
      system = "x86_64-linux";
      pkgs = import nixpkgs { inherit system; config.allowUnfree = true; };
    in {
      nixosConfigurations = {
        main = nixpkgs.lib.nixosSystem {
          inherit system;
          specialArgs = { inherit userName; };
          modules = [
            # Base and features
            ./modules/base.nix
            ./modules/desktop.nix
            ./modules/gaming.nix
            ./modules/virtualization.nix
            ./modules/ai.nix

            # Integrate Home Manager as a NixOS module
            home-manager.nixosModules.home-manager
            ({ config, ... }: {
              home-manager.useGlobalPkgs = true;
              home-manager.useUserPackages = true;
              home-manager.extraSpecialArgs = { inherit userName; };
              home-manager.users.${userName} = import ./home/user.nix; 
            })

            # NOTE: You must add your hardware-configuration.nix import per-machine.
            # For example, copy /etc/nixos/hardware-configuration.nix next to this flake
            # and import it here. We leave it to the host profile files under hosts/.
            ./hosts/main/default.nix
          ];
        };

        vm = nixpkgs.lib.nixosSystem {
          inherit system;
          specialArgs = { inherit userName; };
          modules = [
            ./modules/base.nix
            ./modules/desktop.nix
            ./modules/gaming.nix
            ./modules/virtualization.nix
            ./modules/ai.nix
            home-manager.nixosModules.home-manager
            ({ config, ... }: {
              home-manager.useGlobalPkgs = true;
              home-manager.useUserPackages = true;
              home-manager.extraSpecialArgs = { inherit userName; };
              home-manager.users.${userName} = import ./home/user.nix;
            })
            ./hosts/vm/default.nix
          ];
        };
      };
    };
}

