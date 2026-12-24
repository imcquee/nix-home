{
  pkgs,
  tangled,
  userEmail,
  ...
}:

# Tangled CI runner, exposed to the internet through Tailscale Funnel.
# Before the first rebuild, create the signing key and keep a backup of it:
#   sudo install -d -m 700 /var/lib/secrets
#   sudo openssl ecparam -name prime256v1 -genkey -noout -out /var/lib/secrets/spindle-key.pem
#   sudo chmod 600 /var/lib/secrets/spindle-key.pem
# After it, run once on the host:
#   sudo tailscale funnel --bg 6555
{
  imports = [ tangled.nixosModules.spindle ];

  services.tangled.spindle = {
    enable = true;
    server = {
      # Funnel forwards here; keep the port off the LAN
      listenAddr = "127.0.0.1:6555";
      # The spindle's identity: renaming the machine or tailnet breaks it
      hostname = "nixos.tail4d72e.ts.net";
      owner = "did:plc:ldibjrlgbw3k4azkm25bj5r5";
    };
    keyPath = "/var/lib/secrets/spindle-key.pem";
    # Served publicly by the spindle
    contact.email = userEmail;
    # Empty bucket keeps logs on disk
    artifactStores.s3.bucket = "";
    # Default is 5m, including VM setup
    pipelines.workflowTimeout = "30m";
  };

  # Image used by workflows with `engine: microvm` and `image: nixos`
  systemd.tmpfiles.rules = [
    "L+ /var/lib/spindle/images/nixos - - - - ${
      tangled.packages.${pkgs.stdenv.hostPlatform.system}.spindle-nixos-image
    }"
  ];
}
