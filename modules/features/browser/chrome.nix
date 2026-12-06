# Feature `browser/chrome`: centralized Google Chrome installation, privacy policies, and extensions
{config, ...}: let
  user = config.meta.user;
in {
  nixos.base = {
    config,
    lib,
    ...
  }: let
    cfg = config.browser.chrome;
    tmpInRam = config.boot.tmp.useTmpfs;

    # Chrome Web Store IDs (Google Chrome on Linux requires policies in /etc/opt/chrome/policies/managed/)
    extensions = [
      "ddkjiahejlhfcafbddmgiahcphecmpfh" # uBlock Origin Lite
      "nngceckbapebfimnlniiiahkandclblb" # Bitwarden Password Manager
      "dhdgffkkebhmkfjojejmpbldmpobfkfo" # Tampermonkey
      "gphhapmejobijbbhgpjhcjognlahblep" # GNOME Shell integration
      "icpgjfneehieebagbmdbhnlpiopdcmna" # New Tab Redirect
      "mnjggcdmjocbbbhaepdhchncahnbgone" # SponsorBlock for YouTube - Skip Sponsorships
      "neebplgakaahbhdphmkckjjcegoiijjo" # Keepa - Amazon Price Tracker
      # "pnidmkljnhbjfffciajlcpeldoljnidn" # Linkwarden (currently disabled in your profile)
    ];
  in {
    options.browser.chrome.enable = lib.mkEnableOption "Google Chrome";

    config = lib.mkMerge [
      (lib.mkIf cfg.enable {
        # --- Google Chrome privacy, UX, and extension policies ---
        environment.etc."opt/chrome/policies/managed/policies.json".text = builtins.toJSON {
          # Disable telemetry, crash/usage metrics, and URL-keyed anonymized data collection
          MetricsReportingEnabled = false;
          UrlKeyedAnonymizedDataCollectionEnabled = false;

          # Disable Chrome Ad Privacy / Privacy Sandbox tracking and first-run prompts
          PrivacySandboxPromptEnabled = false;
          PrivacySandboxAdTopicsEnabled = false;
          PrivacySandboxSiteEnabledAdsEnabled = false;
          PrivacySandboxAdMeasurementEnabled = false;

          # Disable built-in password and credit-card managers (Bitwarden is used instead)
          PasswordManagerEnabled = false;
          AutofillCreditCardEnabled = false;

          # Disable promotional popups and background persistence after closing all windows
          PromotionsEnabled = false;
          BackgroundModeEnabled = false;

          # `normal_installed` pre-installs them automatically while still allowing you to disable or remove them
          ExtensionSettings = lib.genAttrs extensions (_: {
            installation_mode = "normal_installed";
            update_url = "https://clients2.google.com/service/update2/crx";
          });
        };
      })

      {
        # --- Package and RAM cache in Home Manager ---
        home-manager.users.${user.username} = {
          lib,
          pkgs,
          ...
        }:
          lib.mkIf cfg.enable {
            home.packages = [
              (pkgs.google-chrome.override {
                commandLineArgs =
                  [
                    "--disable-features=Vulkan"
                  ]
                  ++ lib.optional tmpInRam "--disk-cache-dir=/tmp/google-chrome-cache";
              })
            ];

            # Google Chrome cache in RAM (/tmp/google-chrome-cache) only when /tmp is tmpfs
            systemd.user.tmpfiles.rules = lib.optionals tmpInRam [
              "d /tmp/google-chrome-cache 0700 - - -"
            ];
          };
      }
    ];
  };
}
