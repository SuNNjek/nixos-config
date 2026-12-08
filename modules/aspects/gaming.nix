{ den, ... }:
let
  addUserToGamemodeGroup = { host, user, ... }: {
    nixos.users.users.${user.userName}.extraGroups = [
      "gamemode"
    ];
  };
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

    provides =
      let
        startSteamUwsm = "uwsm start -e -D Steam steam.desktop";
      in
      {
        steam-session =
          { host }:
          {
            nixos =
              { config, lib, pkgs, ... }:
              let
                steamos-session-select = pkgs.writeShellScriptBin "steamos-session-select" ''
                  steam -shutdown
                '';

                gamescopeSession =
                  let
                    env = {
                      STEAM_ENABLE_VOLUME_HANDLER = "1";
                      STEAM_ENABLE_CEC = "1";
                    } // (lib.optionalAttrs config.hardware.nvidia.enabled {
                      GAMESCOPE_NVIDIA_GBM_SCANOUT = "1";
                    });

                    exports = lib.pipe env [
                      (lib.mapAttrsToList (n: v: "export ${n}=${v}"))
                      lib.concatLines
                    ];

                    args = [ "--steam" "--mangoapp" "--expose-wayland" ];
                    steamArgs = [ "-tenfoot" "-steamos3" "-pipewire-dmabuf" ];
                  in
                    pkgs.writeShellScriptBin "gamescope-session" ''
                      ${exports}

                      gamescope ${lib.concatStringsSep " " args} -- steam ${lib.concatStringsSep " " steamArgs} &
                      GAMESCOPE_PID=$1

                      FINALIZED="I'm here" WAYLAND_DISPLAY=gamescope-0 uwsm finalize
                      wait $GAMESCOPE_PID
                    '';

                steamDesktopEntry = pkgs.writeTextFile {
                  name = "steam-uwsm";
                  text = ''
                    [Desktop Entry]
                    Name=Steam
                    Comment=A digital distribution platform
                    Exec=${lib.getExe gamescopeSession}
                    Type=Application
                  '';
                  destination = "/share/wayland-sessions/steam.desktop";
                  derivationArgs = {
                    passthru.providedSessions = [ "steam" ];
                  };
                };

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
                  steamDesktopEntry
                  uwsmDesktopEntry

                  steamos-session-select
                ];

                services.displayManager.sessionPackages = [
                  steamDesktopEntry
                  uwsmDesktopEntry
                ];

                programs.uwsm.enable = true;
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
