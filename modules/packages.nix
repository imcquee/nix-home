{
  pkgs,
  withGUI,
  neovim-nightly-overlay,
}:

with pkgs;

let

  basePackages = [
    # these files are meant to be installed in all scenarios

    # Neovim
    lua-language-server
    neovim-remote
    gcc
    gnumake
    cargo
    rustc
    wget
    unzip
    tree-sitter
    nodejs_22
    dwt1-shell-color-scripts

    # AI nonsense
    copilot-language-server
    github-copilot-cli
    claude-code
    codex

    # Nerd Fonts
    nerd-fonts.jetbrains-mono

    # Language Servers for nix (where else would I put these?)
    nixd
    nil
    codebook

    # Fish (needed for home manager standalone)
    fish
    starship

    # Git
    gh
    lazycommit

    # CL tools
    fzf
    fd
    ncdu
    ripgrep
    fastfetch
    font-awesome
    roboto
    source-sans-pro
    nix-your-shell
    yazi
    bat
    zoxide
    ffmpeg
    pandoc
    jjui
    nushell
    # zenith-nvidia

    # Formatters
    nixfmt

    # DB
    pspg
    jq

    helix

    neovim
    # Neovim nightly
    # neovim-nightly-overlay.packages.${pkgs.stdenv.hostPlatform.system}.default

    spotifyd
  ];
in
basePackages
++ pkgs.lib.optionals withGUI [
  # GUI tools
]
