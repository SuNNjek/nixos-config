{ self, inputs, den, ... }:
{
  #
  # "A historic village that has become new."
  #
  # Old PC that has become "new" in a smaller case.
  #

  den.hosts.x86_64-linux.fuchsia = {
    rootDrive = "/dev/nvme0n1";
    users.robin = { };

    specialisations.steamos = {
      includes = (with den.aspects; [
        (gaming._.boot-into-steam "robin")
      ]);

      inheritParentConfig = true;
    };
  };

  den.aspects.fuchsia = {
    includes = with den.aspects; [
      disko
      disko._.btrfs-root

      limine
      plymouth
      zram
      bluetooth
      nvidia

      locale._.de
      desktop
      niri
      niri._.dux
      dux
      gaming

      matugen._.openrgb    

      development
      image-editing
    ];

    nixos = { ... }: {
      imports = with inputs.nixos-hardware.nixosModules; [
        common-cpu-intel
        common-pc
        common-pc-ssd
      ];

      nixpkgs.overlays = [
        self.overlays.gamescope
      ];

      boot = {
        extraModulePackages = [ ];
        kernelModules = [
          "kvm-intel"
        ];

        initrd = {
          availableKernelModules = [
            "xhci_pci"
            "nvme"
            "usb_storage"
            "sd_mod"
          ];
          kernelModules = [ ];
        };
      };

      hardware = {
        bluetooth.enable = true;
      };

      boot.loader.limine.extraConfig = ''
        remember_last_entry: yes
      '';

      fileSystems = {
        "/mnt/extra" = {
          device = "/dev/disk/by-uuid/58bc4d88-9382-4c9c-acd2-fcb00719c2c9";
          fsType = "btrfs";
          options = [
            "compress=zstd"
            "noatime"
          ];
        };
      };

      services.hardware.openrgb.enable = true;
    };
  };
}
