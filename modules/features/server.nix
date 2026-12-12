# Vertical feature `server`: headless server hardening, boot/network resilience, and minimal footprint
# (inspired by `nix-community/srvos`, loaded by headless hosts such as `vps`).
{config, ...}: let
  user = config.meta.user;
in {
  nixos.server = {lib, ...}: {
    # --- Shell ---
    shell = {
      enable = lib.mkDefault true;
      utils = {
        enable = lib.mkDefault true;
        tools = lib.mkDefault [
          "htop"
          "ncdu"
          "tree"
          "zstd"
        ];
      };
      zsh.enable = lib.mkDefault true;
    };

    # --- Containers ---
    vm.docker.enable = lib.mkDefault true;

    # --- Headless timezone and minimal footprint ---
    time.timeZone = lib.mkDefault "UTC";

    environment = {
      stub-ld.enable = lib.mkDefault false;
      variables.BROWSER = lib.mkDefault "echo";
    };

    fonts.fontconfig.enable = lib.mkDefault false;

    xdg = {
      autostart.enable = lib.mkDefault false;
      icons.enable = lib.mkDefault false;
      menus.enable = lib.mkDefault false;
      mime.enable = lib.mkDefault false;
      sounds.enable = lib.mkDefault false;
    };

    # --- Lightweight server networking and quiet firewall ---
    networking = {
      networkmanager.enable = lib.mkForce false;
      useNetworkd = lib.mkDefault true;

      firewall = {
        enable = lib.mkDefault true;
        # Avoid flooding `dmesg` / `journald` with internet port-scanner noise
        logRefusedConnections = lib.mkDefault false;
      };
    };

    # --- Network sysctl hardening (ignore ICMP redirects, TIME-WAIT assassination protection) ---
    boot.kernel.sysctl = {
      "net.ipv4.conf.all.accept_redirects" = lib.mkDefault 0;
      "net.ipv4.conf.default.accept_redirects" = lib.mkDefault 0;
      "net.ipv4.conf.all.send_redirects" = lib.mkDefault 0;
      "net.ipv4.conf.default.send_redirects" = lib.mkDefault 0;
      "net.ipv6.conf.all.accept_redirects" = lib.mkDefault 0;
      "net.ipv6.conf.default.accept_redirects" = lib.mkDefault 0;
      "net.ipv4.tcp_rfc1337" = lib.mkDefault 1;
    };

    # --- Hardened SSH and brute-force protection ---
    services = {
      openssh = {
        enable = lib.mkDefault true;
        # Trust only declarative NixOS keys (`/etc/ssh/authorized_keys.d/%u`), ignoring mutable `~/.ssh/authorized_keys`
        authorizedKeysFiles = lib.mkForce ["/etc/ssh/authorized_keys.d/%u"];
        settings = {
          AllowUsers = lib.mkDefault [user.username];
          PermitRootLogin = lib.mkDefault "no";
          PasswordAuthentication = lib.mkDefault false;
          KbdInteractiveAuthentication = lib.mkDefault false;
          X11Forwarding = lib.mkDefault false;
          UseDns = lib.mkDefault false;
        };
      };

      fail2ban = {
        enable = lib.mkDefault true;
        bantime-increment.enable = lib.mkDefault true;
      };
    };

    # --- Headless boot resilience, watchdogs, and resource protection ---
    systemd = {
      # Continue booting on minor unit failures instead of dropping to an unreachable local root prompt
      enableEmergencyMode = lib.mkDefault false;

      network.wait-online.anyInterface = lib.mkDefault true;

      sleep.settings.Sleep = {
        AllowSuspend = "no";
        AllowHibernation = "no";
      };

      settings.Manager = {
        RuntimeWatchdogSec = lib.mkDefault "15s";
        RebootWatchdogSec = lib.mkDefault "30s";
        KExecWatchdogSec = lib.mkDefault "1min";
      };

      services = {
        # Restart networkd and resolved atomically instead of stop -> start during `nixos-rebuild switch`
        systemd-networkd.stopIfChanged = lib.mkDefault false;
        systemd-resolved.stopIfChanged = lib.mkDefault false;

        # Sacrifice replaceable Nix builds before live server workloads or `sshd` under memory pressure
        nix-daemon.serviceConfig.OOMScoreAdjust = lib.mkDefault 250;

        # Run periodic garbage collection at lowest CPU and I/O priority
        nix-gc.serviceConfig = {
          CPUSchedulingPolicy = lib.mkDefault "idle";
          IOSchedulingClass = lib.mkDefault "idle";
        };
      };
    };
  };
}
