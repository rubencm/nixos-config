# Feature `network/tailscale`: Tailscale mesh VPN client (WireGuard-based) joined to my Headscale server,
# plus the GNOME Quick Settings toggle when GNOME is enabled.
{config, ...}: let
  user = config.meta.user;
in {
  nixos.base = {
    config,
    lib,
    pkgs,
    ...
  }: let
    cfg = config.network.tailscale;
  in {
    options.network.tailscale = {
      enable = lib.mkEnableOption "Tailscale VPN client";

      loginServer = lib.mkOption {
        type = lib.types.str;
        default = "https://tailscale.rubencm.net";
        description = "Coordination server URL (self-hosted Headscale).";
      };

      authKeyFile = lib.mkOption {
        type = lib.types.str;
        default = "/var/lib/tailscale/authkey";
        description = ''
          Headscale pre-auth key used for the first unattended login (kept out of the repository).
          Autoconnect is skipped when the file does not exist.
        '';
      };
    };

    config = lib.mkIf cfg.enable {
      # GNOME Quick Settings toggle enabled for my user (merged into gnome.nix's `enabled-extensions` list)
      home-manager.users.${user.username} = lib.mkIf config.desktop.gnome.enable {
        dconf.settings."org/gnome/shell".enabled-extensions = [
          "tailscale-gnome-qs@tailscale-qs.github.io"
        ];
      };

      services.tailscale = {
        enable = true;
        # Open UDP 41641 so peers can connect directly instead of through DERP relays
        openFirewall = true;
        # Loose reverse-path filtering so exit nodes and subnet routes work as a client
        useRoutingFeatures = "client";

        # Unattended first login against Headscale (only runs while the node is logged out)
        authKeyFile = cfg.authKeyFile;
        extraUpFlags = ["--login-server=${cfg.loginServer}"];

        # Let my user control Tailscale without sudo (CLI and GNOME Quick Settings toggle)
        extraSetFlags = ["--operator=${user.username}"];
      };

      # Skip autoconnect instead of failing when no pre-auth key has been provisioned
      systemd.services.tailscaled-autoconnect.unitConfig.ConditionPathExists = cfg.authKeyFile;

      # Keep NetworkManager from managing the Tailscale tunnel interface
      networking.networkmanager.unmanaged = lib.mkIf config.networking.networkmanager.enable [
        config.services.tailscale.interfaceName
      ];

      # GNOME Quick Settings toggle (connect/disconnect, exit nodes, peer IPs)
      environment.systemPackages = lib.mkIf config.desktop.gnome.enable [
        pkgs.gnomeExtensions.tailscale-qs
      ];
    };
  };
}
