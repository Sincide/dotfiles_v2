{
  description = "Martin's NixOS Configuration - Modern Flakes + Home Manager (August 2025)";

  inputs = {
    # NixOS 25.05 stable
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-25.05";
    
    # For latest packages when needed
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixos-unstable";
    
    # Home Manager - aligned with NixOS 25.05
    home-manager = {
      url = "github:nix-community/home-manager/release-25.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    
    # Hyprland - latest from official flake
    hyprland.url = "github:hyprwm/Hyprland";
    hyprland-plugins = {
      url = "github:hyprwm/hyprland-plugins";
      inputs.hyprland.follows = "hyprland";
    };
    
    # Hardware-specific optimizations
    nixos-hardware.url = "github:NixOS/nixos-hardware/master";
    
    # Additional flakes for specific functionality
    nix-colors.url = "github:misterio77/nix-colors";
    
    # Secrets management (optional)
    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { self, nixpkgs, nixpkgs-unstable, home-manager, hyprland, nixos-hardware, nix-colors, sops-nix, ... }@inputs: 
    let
      system = "x86_64-linux";
      
      # Create overlay for unstable packages
      overlay-unstable = final: prev: {
        unstable = import nixpkgs-unstable {
          inherit system;
          config.allowUnfree = true;
        };
      };
      
      # Common configuration shared between hosts
      commonModules = [
        # Apply unstable overlay
        ({ config, pkgs, ... }: { nixpkgs.overlays = [ overlay-unstable ]; })
        
        # Home Manager integration
        home-manager.nixosModules.home-manager
        {
          home-manager.useGlobalPkgs = true;
          home-manager.useUserPackages = true;
          home-manager.backupFileExtension = "backup";
          
          # Pass flake inputs to Home Manager
          home-manager.extraSpecialArgs = { 
            inherit inputs; 
            inherit nix-colors;
          };
        }
        
        # Hyprland module
        hyprland.nixosModules.default
        
        # Secrets management
        sops-nix.nixosModules.sops
      ];
      
    in {
      # NixOS system configurations
      nixosConfigurations = {
        # Main desktop system
        "martin-desktop" = nixpkgs.lib.nixosSystem {
          inherit system;
          specialArgs = { inherit inputs; };
          modules = commonModules ++ [
            ./hosts/desktop/configuration.nix
            ./hosts/desktop/hardware-configuration.nix
            nixos-hardware.nixosModules.common-amd-gpu-pro
            nixos-hardware.nixosModules.common-pc
          ];
        };
        
        # VM testing configuration
        "nixos-vm" = nixpkgs.lib.nixosSystem {
          inherit system;
          specialArgs = { inherit inputs; };
          modules = commonModules ++ [
            ./hosts/vm/configuration.nix
            ./hosts/vm/hardware-configuration.nix
          ];
        };
      };
      
      # Home Manager standalone configurations (if needed)
      homeConfigurations = {
        "martin@martin-desktop" = home-manager.lib.homeManagerConfiguration {
          pkgs = nixpkgs.legacyPackages.${system};
          extraSpecialArgs = { inherit inputs nix-colors; };
          modules = [
            ./home/martin.nix
          ];
        };
      };
      
      # Development shells for testing
      devShells.${system}.default = nixpkgs.legacyPackages.${system}.mkShell {
        buildInputs = with nixpkgs.legacyPackages.${system}; [
          nil # Nix LSP
          nixfmt # Nix formatter
          deadnix # Remove unused Nix code
          statix # Nix static analysis
        ];
        
        shellHook = ''
          echo "🚀 Martin's NixOS Development Environment"
          echo "Available commands:"
          echo "  nixos-rebuild switch --flake .#martin-desktop"
          echo "  home-manager switch --flake .#martin@martin-desktop"
          echo "  nix flake update"
        '';
      };
      
      # Formatter for this flake
      formatter.${system} = nixpkgs.legacyPackages.${system}.nixfmt;
    };
}