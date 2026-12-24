{
  pkgs,
  userName,
  homeDir,
  ...
}:

{
  # Enable Docker
  virtualisation.docker.enable = true;

  # Enable Tailscale
  services.tailscale.enable = true;

  # Enable Ollama
  services.ollama = {
    enable = true;
    loadModels = [
      "qwen3.8:27b"
    ];
    package = pkgs.ollama-cuda;
    # Default is 32k; coding agents need more. Keep in sync with dotfiles/pi/models.json
    environmentVariables.OLLAMA_CONTEXT_LENGTH = "131072";
  };

  # Enable OpenWebUI, reachable over Tailscale only. Run once on the host:
  #   sudo tailscale serve --bg --https=8443 8080
  services.open-webui = {
    enable = true;
    host = "127.0.0.1";
    port = 8080;
  };

  # Enable Nginx
  services.nginx = {
    enable = true;

    # Use recommended settings
    recommendedGzipSettings = true;
    recommendedOptimisation = true;
    recommendedProxySettings = true;
    recommendedTlsSettings = true;
  };

  # Let's Encrypt
  security.acme = {
    acceptTerms = true;
    defaults.email = "foo@bar.com";
  };

  # Enable Envfs
  services.envfs.enable = true;

  # Kanata keybindings
  services.kanata = {
    enable = true;
    keyboards.K400.configFile = ../dotfiles/kanata/k400.kbd;
  };

  # Sound
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    jack.enable = true;
  };
}
