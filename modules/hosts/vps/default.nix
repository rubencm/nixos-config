# Host `vps`: lightweight OVH server without desktop (`server` + `vm` + `docker`)
{
  config,
  inputs,
  lib,
  ...
}: {
  flake.nixosConfigurations.vps = inputs.nixpkgs.lib.nixosSystem {
    modules = [
      config.nixos.server
      config.nixos.vm
      (
        {
          config,
          modulesPath,
          ...
        }: {
          imports = [
            (modulesPath + "/profiles/qemu-guest.nix")
          ];

          # --- Containers (`vm.docker` is inherited from `server.nix`) ---
          virtualisation.docker.enableOnBoot = true;

          # --- GitOps auto-deployment from `master` (signed commits only) ---
          deploy.comin.enable = true;

          # --- Networking and firewall ---
          networking = {
            hostName = "vps";

            # Exposed TCP ports on the VPS (22 is opened by `services.openssh` in `server.nix`)
            firewall.allowedTCPPorts = [
              25 # SMTP (SimpleLogin Postfix)
              80 # HTTP (Traefik)
              443 # HTTPS (Traefik)
              465 # SMTPS (SimpleLogin Postfix)
              # 8080 # Traefik
            ];
          };

          # --- Storage (OVH 20 GB disk with Legacy BIOS GRUB + GPT EF02) ---
          storage = {
            device = "/dev/sda";
            firmware = "bios";
          };

          # --- Tuning (Zswap cache in front of /swapfile) ---
          tuning.zswap.enable = true;

          # --- Boot ---
          boot = {
            # Automatically expand the root partition and filesystem on boot if the VPS disk is resized in OVH
            growPartition = true;
            loader.grub.configurationLimit = 3;
          };

          # --- Disk swap backing Zswap (2 GB RAM) ---
          swapDevices = [
            {
              device = "/swapfile";
              size = 2048;
            }
          ];

          # --- Services ---
          services = {
            qemuGuest.enable = true;

            journald.settings.Journal = {
              SystemMaxUse = "50M";
              RuntimeMaxUse = "32M";
            };
          };

          # --- Systemd ---
          systemd = {
            oomd.enableSystemSlice = true;

            # Create the shared external `traefik-network` bridge automatically on boot if missing
            # so independent Docker Compose stacks (Traefik, SimpleLogin, Headscale, web) can attach
            # immediately after a fresh install without manual imperative commands.
            services.docker-traefik-network = {
              description = "Ensure external Docker bridge network traefik-network exists";
              after = ["docker.service"];
              requires = ["docker.service"];
              wantedBy = ["multi-user.target"];
              path = [config.virtualisation.docker.package];
              serviceConfig = {
                Type = "oneshot";
                RemainAfterExit = true;
              };
              script = ''
                if ! docker network inspect traefik-network >/dev/null 2>&1; then
                  docker network create \
                    --driver=bridge \
                    --attachable \
                    --internal=false \
                    traefik-network
                fi
              '';
            };
          };

          # --- Nix (preserve the 20 GB disk and single vCPU) ---
          nix = {
            gc.options = lib.mkForce "--delete-older-than 7d";
            settings = {
              max-jobs = 1;
              cores = 1;
              # Automatically trigger garbage collection during builds/fetches if free disk drops below 1 GiB (freeing up to 3 GiB)
              min-free = 1024 * 1024 * 1024;
              max-free = 3 * 1024 * 1024 * 1024;
            };
            daemonCPUSchedPolicy = "idle";
            daemonIOSchedClass = "idle";
          };
        }
      )
    ];
  };
}
