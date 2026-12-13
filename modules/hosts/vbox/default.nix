# Host `vbox`: VirtualBox test virtual machine (default in scripts/create-vbox-vm.sh)
{
  config,
  inputs,
  ...
}: let
  user = config.meta.user;
in {
  flake.nixosConfigurations.vbox = inputs.nixpkgs.lib.nixosSystem {
    modules = [
      config.nixos.desktop
      config.nixos.vm
      {
        # --- Networking ---
        networking.hostName = "vbox";

        # --- SSH (localhost-only NAT port forward on 2223 -> 22, key-only) ---
        services.openssh = {
          enable = true;
          openFirewall = true;
          settings = {
            PermitRootLogin = "no";
            PasswordAuthentication = false;
          };
        };

        # --- Storage (VirtualBox SATA disk with UEFI + ext4) ---
        storage.device = "/dev/sda";

        # --- Performance tuning ---
        tuning = {
          tmpfs.enable = true;
          zram.enable = true;
        };

        # --- Virtualization (VirtualBox Guest Additions) ---
        virtualisation.virtualbox.guest = {
          enable = true;
          clipboard = true;
          dragAndDrop = true;
        };

        # --- Users ---
        users.users.${user.username}.extraGroups = ["vboxsf"];

        # --- Programs ---
        # Point `nh` (`NH_FLAKE`) directly at the VirtualBox shared folder inside the VM
        programs.nh.flake = "/media/nixos-config";

        # --- Environment ---
        # Avoid Git ownership errors when rebuilding directly from the vboxsf shared folder
        environment.etc."gitconfig".text = ''
          [safe]
            directory = /media/nixos-config
        '';
      }
    ];
  };
}
