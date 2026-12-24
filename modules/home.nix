{
  pkgs,
  lib,
  config,
  specialArgs,
  ...
}:

let
  inherit (specialArgs)
    withGUI
    homeDir
    userName
    neovim-nightly-overlay
    ;
in
{
  imports = [ ./programs.nix ];
  home.username = userName;
  home.homeDirectory = homeDir;
  xdg.enable = true;
  home.stateVersion = "24.05";
  home.packages =
    pkgs.callPackage ./packages.nix { inherit withGUI neovim-nightly-overlay; }
    # Hosts with zellij-app use the Homebrew zellij instead
    ++ lib.optional (!(config.programs.zellij-app.enable or false)) pkgs.zellij;
  home.sessionVariables = {
    PSQL_PAGER = "pspg";
    EDITOR = "nvim";
    PATH = builtins.concatStringsSep ":" [
      # Default Nix profile binaries
      "${config.home.homeDirectory}/.nix-profile/bin"

      # System-wide Nix profile binaries
      "/nix/var/nix/profiles/default/bin"

      # Include existing PATH
      "$PATH"
    ];
  };

  # Allow unfree packages with nix-shell
  home.file.".config/nixpkgs/config.nix".text = ''
    {
      allowUnfree = true;
    }
  '';

  # Copy symlink for zellij
  home.file.".config/zellij".source =
    config.lib.file.mkOutOfStoreSymlink "${homeDir}/nix-home/dotfiles/zellij";

  # Copy symlink for kanata
  home.file.".config/kanata".source =
    config.lib.file.mkOutOfStoreSymlink "${homeDir}/nix-home/dotfiles/kanata";

  # Copy symlink for MangoHud
  home.file.".config/MangoHud".source =
    config.lib.file.mkOutOfStoreSymlink "${homeDir}/nix-home/dotfiles/MangoHud";

  # Copy symlink for Helix
  home.file.".config/helix".source =
    config.lib.file.mkOutOfStoreSymlink "${homeDir}/nix-home/dotfiles/helix";

  # Copy symlink for Yazi
  home.file.".config/yazi".source =
    config.lib.file.mkOutOfStoreSymlink "${homeDir}/nix-home/dotfiles/yazi";

  # Copy symlink for Neovim
  home.file.".config/nvim".source =
    config.lib.file.mkOutOfStoreSymlink "${homeDir}/nix-home/dotfiles/nvim";

  # Copy symlink for Codebook
  home.file.".config/codebook".source =
    config.lib.file.mkOutOfStoreSymlink "${homeDir}/nix-home/dotfiles/codebook";

  # Copy symlink for Niri
  home.file.".config/niri".source =
    config.lib.file.mkOutOfStoreSymlink "${homeDir}/nix-home/dotfiles/niri";

  # Copy symlinks for lazycommit
  home.file.".config/.lazycommit.prompts.yaml".source =
    config.lib.file.mkOutOfStoreSymlink "${homeDir}/nix-home/dotfiles/lazycommit/.lazycommit.prompts.yaml";

  # JJUI
  home.file.".config/jjui".source =
    config.lib.file.mkOutOfStoreSymlink "${homeDir}/nix-home/dotfiles/jjui";

  # Claude Code settings only: the rest of ~/.claude holds credentials and history
  home.file.".claude/settings.json".source =
    config.lib.file.mkOutOfStoreSymlink "${homeDir}/nix-home/dotfiles/claude/settings.json";

  # Copy symlink for Ghostty
  home.file.".config/ghostty".source =
    if pkgs.stdenv.hostPlatform.isDarwin then
      config.lib.file.mkOutOfStoreSymlink "${homeDir}/nix-home/dotfiles/ghostty/darwin"
    else
      config.lib.file.mkOutOfStoreSymlink "${homeDir}/nix-home/dotfiles/ghostty/linux";

  # Allow font configuration
  fonts.fontconfig.enable = true;

  services.swayosd.enable = if withGUI then true else false;
}
