# Feature `tuning/rebar`: early-initrd PCIe Resizable BAR resizing before GPU driver load
{...}: {
  nixos.base = {
    config,
    lib,
    ...
  }: let
    cfg = config.tuning.rebar;
  in {
    options.tuning.rebar = {
      enable = lib.mkEnableOption "early-initrd PCIe Resizable BAR resizing before GPU driver load";

      pciAddress = lib.mkOption {
        type = lib.types.str;
        default = "0000:01:00.0";
        description = "PCI bus address of the discrete GPU (`<domain>:<bus>:<slot>.<func>`).";
      };

      barSizeIndex = lib.mkOption {
        type = lib.types.int;
        default = 13;
        description = "Target BAR1 size index (`13` = 8 GB, where size is `2^index` MB).";
      };
    };

    config = lib.mkIf cfg.enable {
      boot = {
        kernelParams = [
          "pci=realloc"
          "rebar=1"
        ];

        initrd.systemd.services.rebar = {
          description = "Resize GPU BAR1 before loading GPU drivers";
          wantedBy = ["sysinit.target"];
          before = [
            "systemd-modules-load.service"
            "systemd-udevd.service"
            "systemd-udev-trigger.service"
            "sysinit.target"
          ];
          unitConfig = {
            DefaultDependencies = false;
            ConditionKernelCommandLine = "rebar=1";
          };
          serviceConfig = {
            Type = "oneshot";
            RemainAfterExit = true;
          };
          script = ''
            dev="/sys/bus/pci/devices/${cfg.pciAddress}"
            if [ ! -e "$dev/resource1_resize" ]; then
              echo "rebar: $dev/resource1_resize not found" > /dev/kmsg
              exit 0
            fi

            echo "rebar: attempting BAR1 resize to index ${toString cfg.barSizeIndex} on ${cfg.pciAddress}" > /dev/kmsg

            for fb in simple-framebuffer efi-framebuffer; do
              if [ -e "/sys/bus/platform/drivers/$fb/$fb.0" ]; then
                if echo "$fb.0" > "/sys/bus/platform/drivers/$fb/unbind" 2>/dev/kmsg; then
                  echo "rebar: unbound $fb.0" > /dev/kmsg
                else
                  echo "rebar: could not unbind $fb.0" > /dev/kmsg
                fi
              fi
            done

            if echo ${toString cfg.barSizeIndex} > "$dev/resource1_resize" 2>/dev/kmsg; then
              echo "rebar: SUCCESS resized BAR1 to index ${toString cfg.barSizeIndex}!" > /dev/kmsg
            else
              echo "rebar: FAILED to resize BAR1 (rc=$?), continuing boot normally" > /dev/kmsg
            fi
          '';
        };
      };
    };
  };
}
