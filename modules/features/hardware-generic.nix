# Feature `hardware-generic`: generic initrd storage drivers, boot timeout, DHCP, and platform defaults.
# Disk partitioning, filesystems, LUKS2, and UEFI/BIOS bootloaders are managed declaratively in `disko.nix`.
{...}: {
  nixos.base = {
    lib,
    modulesPath,
    ...
  }: {
    imports = [
      (modulesPath + "/installer/scan/not-detected.nix")
    ];

    # --- Boot and kernel ---
    boot = {
      loader.timeout = lib.mkDefault 1;

      initrd = {
        # Note: do NOT wrap `listOf` options in `lib.mkDefault`, otherwise Nixpkgs's normal-priority
        # defaults discard VirtIO (`virtio_pci`, `virtio_scsi`, `virtio_blk`) instead of merging lists.
        availableKernelModules = [
          "ahci"
          "ata_piix"
          "nvme"
          "virtio_pci"
          "virtio_scsi"
          "virtio_blk"
          "xhci_pci"
          "ehci_pci"
          "usb_storage"
          "usbhid"
          "sd_mod"
          "sr_mod"
        ];
      };
    };

    # --- Services ---
    # LVFS firmware updater for physical hardware (disabled on virtual machines like `vbox` and `vps`)
    services.fwupd.enable = lib.mkDefault true;

    # --- Networking and platform ---
    networking.useDHCP = lib.mkDefault true;
    nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";
  };
}
