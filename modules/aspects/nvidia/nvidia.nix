{ inputs, den, ... }:
{
  den.aspects.nvidia = {
    includes = [
      (den.batteries.unfree [
        "nvidia-x11"
        "nvidia-settings"
      ])
    ];

    nixos = { config, ... }:
      let
        nvidia = config.boot.kernelPackages.nvidiaPackages.stable;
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

          package = nvidia // {
            open = nvidia.open.overrideAttrs (old: {
              patches = (old.patches or []) ++ [
                ./nvidia-open-noncontig-alloc.patch
              ];
            });
          };
        };
      };
  };
}
