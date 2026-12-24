{
  pkgs,
  tangled,
  userEmail,
  ...
}:

# Tangled CI runner, exposed to the internet through Tailscale Funnel.
{
  imports = [ tangled.nixosModules.spindle ];

  services.tangled.spindle = {
    enable = true;
    server = {
      listenAddr = "127.0.0.1:6555";
      hostname = "nixos.tail4d72e.ts.net";
      owner = "did:plc:ldibjrlgbw3k4azkm25bj5r5";
    };
    keyPath = "/var/lib/secrets/spindle-key.pem";
    contact.email = userEmail;
    artifactStores.s3.bucket = "";
    pipelines.workflowTimeout = "30m";
  };

  # CI secrets sit in a world-readable database in here
  systemd.services.spindle.serviceConfig.StateDirectoryMode = "0700";

  # Image used by workflows with `engine: microvm` and `image: nixos`
  systemd.tmpfiles.rules = [
    "L+ /var/lib/spindle/images/nixos - - - - ${
      tangled.packages.${pkgs.stdenv.hostPlatform.system}.spindle-nixos-image
    }"
  ];
}
