{ inputs, den, ... }:
let
  hostAspect =
    { host, ... }:
    {
      nixos = { ... }: {
        imports = with inputs.nixos-hardware.nixosModules; [
          common-cpu-intel
          common-pc
          common-pc-ssd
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

        services.hardware.openrgb.enable = true;
      };
    };

  sharedAspects = with den.aspects; [
    disko
    disko._.btrfs-root

    limine
    plymouth
    zram
    bluetooth
    nvidia

    locale._.de
    desktop
    gaming

    matugen._.openrgb

    hostAspect
  ];
in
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
      includes = sharedAspects ++ (with den.aspects; [
        gaming._.boot-into-steam

        ({ host, ... }: {
          nixos = { lib, ... }: {
            # HACK: Add unfree option because specialisation doesn't include it yet(?)
            options.unfree.packages = lib.mkOption {
              type = lib.types.listOf lib.types.str;
              defaultText = lib.literalExpression "[ ]";
              default = [ ];
            };

            config = {
              nixpkgs.config.allowUnfree = true;
            };
          };
        })

        ({ host, ... }: {
          nixos =
            { lib, pkgs, ... }:
            let
              gamescopeSession = pkgs.writeShellScriptBin "gamescope-session" ''
                gamescope --steam -- steam -tenfoot -steamos3 -pipewire-dmabuf
              '';
            in
            {
              # programs.uwsm = {
              #   enable = true;
              #   waylandCompositors = {
              #     gamescope = {
              #       prettyName = "Gamescope";
              #       comment = "Gamescope managed by UWSM";
              #       binPath = "${lib.getExe gamescopeSession}";
              #     };
              #   };
              # };

              services = {
                greetd = {
                  enable = true;
                  settings = {
                    default_session = {
                      command = "${lib.getExe gamescopeSession}";
                      user = "robin";
                    };
                  };
                };
              };
            };
        })
      ]);

      inheritParentConfig = false;
    };
  };

  den.aspects.fuchsia = {
    includes = sharedAspects ++ (with den.aspects; [
      niri
      niri._.dux
      dux

      development
      image-editing
    ]);
  };
}
