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
          gamemode.enable = true;
          gamescope = {
            enable = true;
            capSysNice = true;
          };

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

              gamescopeSession =
                let
                  inherit (config.programs.steam.gamescopeSession) env args steamArgs;

                  exports = lib.pipe env [
                    (lib.mapAttrsToList (n: v: "export ${n}=${v}"))
                    lib.concatLines
                  ];
                in
                  pkgs.writeShellScriptBin "gamescope-session" ''
                    ${exports}

                    gamescope ${lib.concatStringsSep " " args} -- steam ${lib.concatStringsSep " " steamArgs} &>/dev/null
                  '';

              steamDesktopEntry = pkgs.writeTextFile {
                name = "steam";
                text = ''
                  [Desktop Entry]
                  Name=Steam
                  Comment=Start Steam Big Picture
                  Exec=gamescope-session
                  Type=Application
                '';
                destination = "/share/wayland-sessions/steam.desktop";
                derivationArgs = {
                  passthru.providedSessions = [ "steam" ];
                };
              };
            in
            {
              environment.systemPackages = [
                gamescopeSession
                steamDesktopEntry
                steamos-session-select
              ];

              services.displayManager.sessionPackages = [
                steamDesktopEntry
              ];

              security.rtkit.enable = true;

              # Used to configure the custom session, so deliberately not enabled
              programs.steam.gamescopeSession = {
                args = [ "--steam" "--mangoapp" "--rt" ];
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
                    command = "gamescope-session";
                  };
                };
              };
            };
        };
    };
  };
}
