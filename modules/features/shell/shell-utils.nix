# Feature `shell/shell-utils`: terminal CLI utilities, compression, network diagnostics, and Git delta
{config, ...}: let
  user = config.meta.user;

  allTools = [
    "bat"
    "bind"
    "btop"
    "cloc"
    "delta"
    "duf"
    "eza"
    "fastfetch"
    "fd"
    "file"
    "fzf"
    "htop"
    "inetutils"
    "jq"
    "ncdu"
    "nethogs"
    "p7zip"
    "pciutils"
    "pv"
    "ripgrep"
    "tealdeer"
    "tree"
    "unrar"
    "unzip"
    "usbutils"
    "xz"
    "yq"
    "zip"
    "zoxide"
    "zstd"
  ];
in {
  nixos.base = {
    config,
    lib,
    pkgs,
    ...
  }: let
    cfg = config.shell.utils;
    has = tool: builtins.elem tool cfg.tools;
  in {
    options.shell.utils = {
      enable = lib.mkEnableOption "terminal CLI utilities and diagnostics";

      tools = lib.mkOption {
        type = lib.types.listOf (lib.types.enum allTools);
        default = allTools;
        description = "Subset of CLI utilities to install when `shell.utils.enable` is active.";
      };
    };

    config = lib.mkMerge [
      (lib.mkIf cfg.enable {
        environment.systemPackages =
          # --- Files and compression ---
          lib.optional (has "duf") pkgs.duf # Modern disk usage/free utility (df alternative)
          ++ lib.optional (has "file") pkgs.file # Identify file types and binary architectures
          ++ lib.optional (has "ncdu") pkgs.ncdu # Interactive disk usage analyzer by directory
          ++ lib.optional (has "pv") pkgs.pv # Pipe viewer (progress bar and throughput for data streams)
          ++ lib.optional (has "tree") pkgs.tree # Display directory and file structure as a tree
          ++ lib.optional (has "unrar") pkgs.unrar # Extractor for RAR compressed archives
          ++ lib.optional (has "unzip") pkgs.unzip # Extractor for ZIP compressed archives
          ++ lib.optional (has "zip") pkgs.zip # Compressor for ZIP archives
          ++ lib.optional (has "xz") pkgs.xz # Compressor and decompressor for .xz / .tar.xz files
          ++ lib.optional (has "p7zip") pkgs.p7zip # 7-Zip (7z) utility for compressing and extracting multiple formats
          ++ lib.optional (has "zstd") pkgs.zstd # Fast Zstandard compression tool
          # --- Networking ---
          ++ lib.optional (has "bind") pkgs.bind # DNS query and diagnostic utilities (dig, nslookup, host)
          ++ lib.optional (has "inetutils") (lib.lowPrio pkgs.inetutils) # Classic networking utilities (telnet, ftp, whois, ping)
          ++ lib.optional (has "nethogs") pkgs.nethogs # Network bandwidth usage monitor grouped by process
          # --- Hardware ---
          ++ lib.optional (has "pciutils") pkgs.pciutils # lspci
          ++ lib.optional (has "usbutils") pkgs.usbutils; # lsusb
      })

      {
        home-manager.users.${user.username} = {
          lib,
          pkgs,
          ...
        }:
          lib.mkIf cfg.enable {
            home = {
              packages =
                lib.optional (has "cloc") pkgs.cloc # Count Lines of Code across programming languages
                ++ lib.optional (has "yq") pkgs.yq-go; # Command-line YAML, JSON, XML, and TOML processor (yq)

              shellAliases =
                lib.optionalAttrs (has "bat") {cat = "bat";}
                // lib.optionalAttrs (has "eza") {ls = "eza";}
                // lib.optionalAttrs (has "fd") {find = "fd";}
                // lib.optionalAttrs (has "ripgrep") {grep = "rg";};
            };

            programs = {
              bat = {
                enable = has "bat";
                extraPackages = with pkgs.bat-extras; [
                  batman # Syntax-highlighted man pages (`batman <cmd>`)
                ];
                config = {
                  pager = "less -FR";
                  style = "numbers,changes,header";
                };
              };
              btop = {
                enable = has "btop";
                settings = {
                  rounded_corners = true;
                  proc_tree = true;
                  update_ms = 1000;
                };
              };
              delta = {
                enable = has "delta";
                enableGitIntegration = has "delta";
                options = {
                  navigate = true;
                  side-by-side = true;
                  line-numbers = true;
                };
              };
              eza = {
                enable = has "eza";
                icons = "auto";
                git = true;
                extraOptions = [
                  "--group-directories-first"
                  "--header"
                ];
              };
              # Unwrapped build avoids pulling ~160 MiB of optional GUI/image libraries onto headless servers
              fastfetch = {
                enable = has "fastfetch";
                package = pkgs.fastfetch-unwrapped;
              };
              fd.enable = has "fd";
              fzf = {
                enable = has "fzf";
                defaultCommand = lib.mkIf (has "fd") "fd --type f --hidden --exclude .git";
                fileWidget = {
                  command = lib.mkIf (has "fd") "fd --type f --hidden --exclude .git";
                  options = lib.optional (has "bat") "--preview 'bat --color=always --style=numbers --line-range=:200 {}'";
                };
                changeDirWidget = {
                  command = lib.mkIf (has "fd") "fd --type d --hidden --exclude .git";
                  options = lib.optional (has "eza") "--preview 'eza --tree --level=2 --color=always {}'";
                };
              };
              htop.enable = has "htop"; # to be removed
              jq.enable = has "jq";
              ripgrep = {
                enable = has "ripgrep";
                arguments = [
                  "--smart-case"
                  "--hidden"
                  "--glob=!.git/*"
                ];
              };
              tealdeer = {
                enable = has "tealdeer";
                enableAutoUpdates = true;
                settings.display = {
                  compact = false;
                  use_pager = true;
                };
              };
              zoxide = {
                enable = has "zoxide";
                options = ["--cmd cd"];
              };
            };
          };
      }
    ];
  };
}
