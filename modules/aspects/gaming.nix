{ den, ... }:
let
  addUserToGamemodeGroup = { host, user, ... }: {
    nixos.users.users.${user.userName}.extraGroups = [
      "gamemode"
    ];
  };

  startSteamUwsm = "uwsm start -e -D Steam steam.desktop";
in
{
  den.aspects.gaming = {
    includes = [
      (den.batteries.unfree [
        "steam"
        "steam-unwrapped"
        "lsfg-vk"
        "lsfg-vk-ui"
      ])

      addUserToGamemodeGroup

      den.aspects.matugen._.steam
    ];

    nixos =
      { pkgs, ... }:
      {
        programs = {
          gamescope.enable = true;
          gamemode.enable = true;

          steam = {
            enable = true;
            protontricks.enable = true;

            # Enable wayland by default on proton (only for steam though)
            package = pkgs.steam.override (prev: {
              extraEnv = (prev.extraEnv or { }) // {
                PROTON_ENABLE_WAYLAND = 1;
              };
            });

            extraCompatPackages = with pkgs; [
              proton-ge-bin
            ];

            # Open ports for some functionality in the firewall
            remotePlay.openFirewall = true;
            localNetworkGameTransfers.openFirewall = true;
          };
        };

        services.udev.packages = with pkgs; [
          steam-devices-udev-rules
        ];
      };

    homeManager =
      { pkgs, ... }:
      let
        steamAutostart = pkgs.makeDesktopItem {
          name = "steam";
          desktopName = "Steam";
          exec = "steam -nochatui -nofriendsui -silent";
        };
      in
      {
        home.packages = with pkgs; [
          protonup-rs
          prismlauncher

          lsfg-vk
          lsfg-vk-ui

          (faugus-launcher.override {
            lsfgSupport = true;
          })
        ];

        programs.mangohud = {
          enable = true;
          enableSessionWide = true;

          settings = {
            no_display = true;
            wine = true;
            display_server = true;
          };
        };

        xdg.autostart.entries = [
          "${steamAutostart}/share/applications/steam.desktop"
        ];
      };

    provides = {
      steam-session =
        { host }:
        {
          nixos =
            { config, lib, pkgs, ... }:
            let
              steamos-session-select = pkgs.writeShellScriptBin "steamos-session-select" ''
                steam -shutdown
              '';

              uwsmDesktopEntry = pkgs.writeTextFile {
                name = "steam-uwsm";
                text = ''
                  [Desktop Entry]
                  Name=Steam (UWSM)
                  Comment=A digital distribution platform
                  Exec=${startSteamUwsm}
                  Type=Application
                '';
                destination = "/share/wayland-sessions/steam-uwsm.desktop";
                derivationArgs = {
                  passthru.providedSessions = [ "steam-uwsm" ];
                };
              };
            in
            {
              environment.systemPackages = [
                uwsmDesktopEntry
                steamos-session-select
              ];

              services.displayManager.sessionPackages = [ uwsmDesktopEntry ];

              programs = {
                uwsm.enable = true;

                steam.gamescopeSession = {
                  enable = true;

                  args = [ "--mangoapp" "--steam" ];
                  steamArgs = [ "-tenfoot" "-steamos3" "-pipewire-dmabuf" ];

                  env = {
                    STEAM_ENABLE_VOLUME_HANDLER = "1";
                    STEAM_ENABLE_CEC = "1";
                  } // (lib.optionalAttrs config.hardware.nvidia.enabled {
                    GAMESCOPE_NVIDIA_GBM_SCANOUT = "1";
                  });
                };
              };
            };
        };

      boot-into-steam =
        userName:
        { host, ... }:
        {
          nixos =
            { ... }:
            {
              services.greetd = {
                settings = {
                  initial_session = {
                    user = userName;
                    command = startSteamUwsm;
                  };
                };
              };
            };
        };
    };
  };
}
