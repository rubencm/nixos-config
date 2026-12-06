# Feature `browser/firefox`: centralized Mozilla Firefox installation, policies, and extensions
{config, ...}: let
  user = config.meta.user;
in {
  nixos.base = {
    config,
    lib,
    ...
  }: let
    cfg = config.browser.firefox;
    gnomeEnabled = config.desktop.gnome.enable;
    tmpInRam = config.boot.tmp.useTmpfs;

    mkExtension = slug: {
      installation_mode = "normal_installed";
      install_url = "https://addons.mozilla.org/firefox/downloads/latest/${slug}/latest.xpi";
    };
  in {
    options.browser.firefox.enable = lib.mkEnableOption "Mozilla Firefox";

    config.home-manager.users.${user.username} = {
      lib,
      pkgs,
      ...
    }:
      lib.mkIf cfg.enable {
        programs.firefox = {
          enable = true;
          nativeMessagingHosts = lib.optionals gnomeEnabled [
            pkgs.gnome-browser-connector
          ];

          policies = {
            DisableTelemetry = true;
            DisableFirefoxStudies = true;
            DisablePocket = true;
            OfferToSaveLogins = false;
            PasswordManagerEnabled = false;
            DontCheckDefaultBrowser = true;

            Certificates.ImportEnterpriseRoots = true;

            FirefoxHome = {
              SponsoredTopSites = false;
              SponsoredPocket = false;
              Pocket = false;
            };

            # Mirror Chrome extensions (`normal_installed` allows disabling/removing them manually)
            ExtensionSettings = {
              "uBlock0@raymondhill.net" = mkExtension "ublock-origin";
              "chrome-gnome-shell@gnome.org" = mkExtension "gnome-shell-integration";
              "sponsorBlocker@ajay.app" = mkExtension "sponsorblock";
            };

            Preferences = lib.optionalAttrs tmpInRam {
              "browser.cache.disk.parent_directory" = {
                Value = "/tmp/firefox-cache";
                Status = "default";
              };
            };
          };
        };

        systemd.user.tmpfiles.rules = lib.optionals tmpInRam [
          "d /tmp/firefox-cache 0700 - - -"
        ];
      };
  };
}
