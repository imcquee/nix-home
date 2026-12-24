{
  description = "NixOS + Portable Linux + Darwin configuration";

  inputs = {
    hdrvulkan.url = "github:TheTallestJJ/vulkan-hdr-layer-flake/8a003118967530c6da2eba76aa1d89a7161cf9f3";
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    home-manager.url = "github:nix-community/home-manager";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";
    nix-darwin.url = "github:LnL7/nix-darwin";
    nix-darwin.inputs.nixpkgs.follows = "nixpkgs";
jj-starship.url = "github:dmmulroy/jj-starship";
    neovim-nightly-overlay.url = "github:nix-community/neovim-nightly-overlay";
    jovian-nixos.url = "github:jovian-experiments/jovian-nixos";
    nix-homebrew = {
      url = "github:zhaofengli-wip/nix-homebrew";
      inputs.brew-src.follows = "brew-src";
    };
    # Pinned past nix-homebrew's default: homebrew-core needs manifest_sha256 (brew >= 7.0.16).
    # hosts/MBA2025/homebrew.nix reads the version from this ref.
    brew-src = {
      url = "github:Homebrew/brew/7.0.16";
      flake = false;
    };
    homebrew-bundle = {
      url = "github:homebrew/homebrew-bundle";
      flake = false;
    };
    homebrew-core = {
      url = "github:homebrew/homebrew-core";
      flake = false;
    };
    homebrew-cask = {
      url = "github:homebrew/homebrew-cask";
      flake = false;
    };
    homebrew-jetbrains-utils = {
      url = "github:JetBrains/homebrew-utils";
      flake = false;
    };
    homebrew-ardia = {
      url = "github:ardia-browser/homebrew-tap";
      flake = false;
    };
    zen-browser.url = "github:MarceColl/zen-browser-flake";
    nur.url = "github:nix-community/NUR";
    claude-code.url = "github:sadjow/claude-code-nix";
    multiverse.url = "github:fzakaria/nixpkgs-multiverse";
  };

  outputs =
    {
      jj-starship,
      nixpkgs,
      home-manager,
      nix-darwin,
      nix-homebrew,
      jovian-nixos,
      nur,
      claude-code,
      ...
    }@inputs:
    let
      # User Information
      userInfo = {
        userName = "imcquee";
        fullName = "Isaac McQueen";
        userEmail = "imcqueendev@gmail.com";
      };

      # Common Configurations
      linux_x86 = "x86_64-linux";
      darwin_x86 = "x86_64-darwin";
      darwin_ARM = "aarch64-darwin";

      # Conditional defaults
      defaults = {
        withGUI = false;
        homeDir = "/home/${userInfo.userName}";
      };
    in
    {
      # Configuration for my dev machine
      nixosConfigurations.dev = nixpkgs.lib.nixosSystem {
        system = linux_x86;
        specialArgs =
          inputs
          // userInfo
          // {
            withGUI = true;
            homeDir = defaults.homeDir;
            inputs = inputs;
          };
        modules = [
          ./hosts/dev/configuration.nix
          ./hosts/dev/hardware-configuration.nix
          ./modules/path.nix
          ./modules/nvidia.nix
          ./modules/services.nix
          ./modules/elevated-packages.nix
          ./modules/niri.nix
          { nixpkgs.overlays = [ nur.overlays.default claude-code.overlays.default ]; }
          home-manager.nixosModules.home-manager
          ./modules/home-manager.nix
        ];
      };

      # Configuration for my gaming machine
      nixosConfigurations.gaming = nixpkgs.lib.nixosSystem {
        system = linux_x86;
        specialArgs =
          inputs
          // userInfo
          // {
            withGUI = true;
            homeDir = defaults.homeDir;
            inputs = inputs;
          };
        modules = [
          ./hosts/dev/configuration.nix
          ./hosts/dev/hardware-configuration.nix
          ./modules/path.nix
          ./modules/nvidia.nix
          ./modules/elevated-packages.nix
          ./modules/gaming.nix
          jovian-nixos.nixosModules.default
          { nixpkgs.overlays = [ nur.overlays.default claude-code.overlays.default ]; }
          home-manager.nixosModules.home-manager
          ./modules/home-manager.nix
        ];
      };

      # Darwin Configuration
      darwinConfigurations."MBP2018" = nix-darwin.lib.darwinSystem {
        system = darwin_x86;
        specialArgs =
          inputs
          // userInfo
          // {
            withGUI = defaults.withGUI;
            homeDir = "/Users/${userInfo.userName}";
          };
        modules = [
          { nixpkgs.overlays = [ claude-code.overlays.default ]; }
          ./hosts/MBP2018/configuration.nix
          nix-homebrew.darwinModules.nix-homebrew
          ./hosts/MBP2018/homebrew.nix
          ./modules/path.nix
          home-manager.darwinModules.home-manager
          ./modules/home-manager.nix
        ];
      };

      # Darwin Configuration
      darwinConfigurations."mini" = nix-darwin.lib.darwinSystem {
        system = darwin_ARM;
        specialArgs =
          inputs
          // userInfo
          // {
            withGUI = defaults.withGUI;
            homeDir = "/Users/${userInfo.userName}";
          };
        modules = [
          { nixpkgs.overlays = [ claude-code.overlays.default ]; }
          ./hosts/mini/configuration.nix
          nix-homebrew.darwinModules.nix-homebrew
          ./hosts/mini/homebrew.nix
          ./modules/path.nix
          home-manager.darwinModules.home-manager
          ./modules/home-manager.nix
        ];
      };

      # Darwin Configuration
      darwinConfigurations."MBA2025" = nix-darwin.lib.darwinSystem {
        system = darwin_ARM;
        specialArgs =
          inputs
          // userInfo
          // {
            withGUI = defaults.withGUI;
            homeDir = "/Users/${userInfo.userName}";
          };
        modules = [
          {
            nixpkgs.overlays = [
              jj-starship.overlays.default
              claude-code.overlays.default
              (inputs.multiverse.lib.pinOverlay { pins.yt-dlp = "2026.03.17"; })
            ];
          }
          ./hosts/MBA2025/configuration.nix
          nix-homebrew.darwinModules.nix-homebrew
          ./hosts/MBA2025/homebrew.nix
          ./modules/path.nix
          home-manager.darwinModules.home-manager
          ./modules/home-manager.nix
        ];
      };

      # Universal configuration for use in non-nix situations
      homeConfigurations.universal = home-manager.lib.homeManagerConfiguration {
        pkgs = import nixpkgs {
          system = linux_x86;
          config = {
            allowUnfree = true;
          };
          overlays = [ claude-code.overlays.default ];
        };
        extraSpecialArgs = {
          withGUI = defaults.withGUI;
          homeDir = defaults.homeDir;
          neovim-nightly-overlay = inputs.neovim-nightly-overlay;
        }
        // userInfo;
        modules = [ ./modules/home.nix ];
      };

      # Build ISO image
      nixosConfigurations.iso = nixpkgs.lib.nixosSystem { modules = [ ./hosts/iso/configuration.nix ]; };
    };
}
