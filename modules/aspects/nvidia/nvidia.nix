{ inputs, den, ... }:
{
  den.aspects.nvidia = {
    includes = [
      (den.batteries.unfree [
        "nvidia-x11"
        "nvidia-settings"
      ])
    ];

    nixos = { config, pkgs, lib, ... }:
      let
        nvidia = config.boot.kernelPackages.nvidiaPackages.stable;

        inherit (lib)
          pipe
          readDir
          filterAttrs
          mapAttrsToList
        ;
      in {
        imports = with inputs.nixos-hardware.nixosModules; [
          common-gpu-nvidia-nonprime
        ];

        boot.kernelModules = [
          "nvidia"
          "nvidia_modeset"
          "nvidia_drm"
        ];

        hardware.nvidia = {
          open = true;
          nvidiaSettings = true;

          moduleParams.nvidia.NVreg_RegistryDwords = "RMDisableNoncontigAlloc=1";

          # Patch driver to fix flickering in gamescope
          package = nvidia // {
            open = nvidia.open.overrideAttrs (old: {
              patches = (old.patches or []) ++ [
                ./patches/nvidia/nvidia-open-noncontig-alloc.patch
              ];
            });
          };
        };

        # Also patch gamescope itself
        programs.gamescope = {
          env = {
            GAMESCOPE_NVIDIA_GBM_SCANOUT = "1";
          };

          package = pkgs.gamescope.overrideAttrs (old: {
            patches = (old.patches or []) ++ (pipe (readDir ./patches/gamescope) [
              (filterAttrs (n: v: v == "regular"))
              (mapAttrsToList (n: v: ./patches/gamescope/${n}))
            ]);
          });
        };
      };
  };
}
