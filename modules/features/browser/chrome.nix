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
        environment.etc."opt/chrome/policies/managed/policies.json".text = builtins.toJSON (
          {
            # Disable telemetry, crash/usage metrics, surveys, and URL-keyed anonymized data collection
            MetricsReportingEnabled = false;
            SafeBrowsingExtendedReportingEnabled = false;
            UrlKeyedAnonymizedDataCollectionEnabled = false;
            FeedbackSurveysEnabled = false;
            UserFeedbackAllowed = false;
            SearchSuggestEnabled = false;
            AlternateErrorPagesEnabled = false;
            NetworkPredictionOptions = 2; # Never pre-resolve/pre-fetch unclicked links
            ChromeVariations = 1; # Disable A/B experiments (Finch) while keeping critical security fixes

            # Disable Chrome Ad Privacy / Privacy Sandbox tracking, third-party cookies, and WebRTC IP leaks
            PrivacySandboxPromptEnabled = false;
            PrivacySandboxAdTopicsEnabled = false;
            PrivacySandboxSiteEnabledAdsEnabled = false;
            PrivacySandboxAdMeasurementEnabled = false;
            BlockThirdPartyCookies = true;
            WebRtcIPHandling = "default_public_interface_only"; # Prevent LAN/VPN IP leaks while keeping calls working
            DefaultNotificationsSetting = 2; # Block all website notification prompts
            DefaultSensorsSetting = 2; # Block access to motion/ambient-light sensors
            DefaultLocalFontsSetting = 2; # Block local font enumeration (anti-fingerprinting)
            DefaultIdleDetectionSetting = 2; # Block idle/away detection
            DefaultWindowManagementSetting = 2; # Block multi-monitor layout queries
            DefaultWebBluetoothGuardSetting = 2; # Block WebBluetooth prompts
            DefaultSerialGuardSetting = 2; # Block WebSerial prompts
            DefaultFileSystemReadGuardSetting = 2; # Block web File System Access API reads
            DefaultFileSystemWriteGuardSetting = 2; # Block web File System Access API writes

            # Disable built-in password, address, and payment managers (Bitwarden is used instead)
            PasswordManagerEnabled = false;
            PasswordLeakDetectionEnabled = false;
            AutofillAddressEnabled = false;
            AutofillCreditCardEnabled = false;
            PaymentMethodQueryEnabled = false;

            # Disable Chrome AI features, shopping sidebar, Lens overlay, promotions, Cast, and background mode
            GenAiDefaultSettings = 2; # Disable built-in generative AI features without sending data
            ShoppingListEnabled = false;
            LensOverlaySettings = 1; # Disable Google Lens overlay button
            BrowserLabsEnabled = false;
            ClickToCallEnabled = false;
            SharedClipboardEnabled = false;
            SideSearchEnabled = false;
            NTPCardsVisible = false;
            MediaRecommendationsEnabled = false;
            EnableMediaRouter = false; # Disable Chromecast LAN discovery/casting
            LiveCaptionEnabled = false;
            LiveTranslateEnabled = false;
            PromotionsEnabled = false;
            BackgroundModeEnabled = false;
            TranslateEnabled = false;

            # Security, DNS, and UX defaults
            HttpsOnlyMode = "force_enabled"; # Warn before loading plain HTTP sites
            DnsOverHttpsMode = "off"; # Always use system DNS (systemd-resolved / Tailscale / LAN)
            BuiltInDnsClientEnabled = false; # Force OS resolver instead of Chrome's internal DNS client
            ShowFullUrlsInAddressBar = true;
            BookmarkBarEnabled = true;
            DownloadDirectory = user.dirs.downloads;
            DefaultBrowserSettingEnabled = false; # Disable "Make Chrome your default browser" nag
            RestoreOnStartup = 1; # Reopen tabs from the previous session
            SpellcheckEnabled = true;
            SpellCheckServiceEnabled = false; # Keep local offline spellcheck, disable cloud spellcheck
            SpellcheckLanguage = [
              "en-US"
              "es"
            ];

            # `normal_installed` pre-installs them automatically while still allowing you to disable or remove them
            ExtensionSettings = lib.genAttrs extensions (_: {
              installation_mode = "normal_installed";
              update_url = "https://clients2.google.com/service/update2/crx";
            });
          }
          // lib.optionalAttrs config.tuning.laptop.enable {
            # Enable Memory Saver on laptops to sleep inactive tabs and save RAM/battery
            HighEfficiencyModeEnabled = true;
          }
        );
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
