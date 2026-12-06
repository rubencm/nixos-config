# Vertical feature `vm`: shared configuration for virtual machine guests (`vbox` and `vps`).
# Disables physical firmware (~1.5 GB), `fwupd`, and nested VirtualBox host, and enables periodic `fstrim`.
{...}: {
  nixos.vm = {
    hardware.enableRedistributableFirmware = false;
    vm.virtualbox.enable = false;

    services = {
      fstrim.enable = true;
      fwupd.enable = false;
    };
  };
}
