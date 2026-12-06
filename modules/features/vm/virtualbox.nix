# Feature `vm/virtualbox`: VirtualBox host hypervisor, `vboxusers` group, and KVM parameter
{config, ...}: let
  user = config.meta.user;
in {
  nixos.base = {
    config,
    lib,
    ...
  }: let
    cfg = config.vm.virtualbox;
  in {
    options.vm.virtualbox.enable = lib.mkEnableOption "VirtualBox host";

    config = lib.mkIf cfg.enable {
      # --- Virtualization ---
      virtualisation.virtualbox.host.enable = true;

      # Prevents KVM from grabbing VT-x/AMD-V at boot when using VirtualBox
      boot.kernelParams = [
        "kvm.enable_virt_at_load=0"
      ];

      # --- Users ---
      users.users.${user.username}.extraGroups = [
        "vboxusers"
      ];
    };
  };
}
