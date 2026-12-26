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

              steamos-select-branch = pkgs.writeShellScriptBin "steamos-select-branch" ''
                >&2 echo "[STEAMOS] $0: stub called with $*"
                case "$1" in
                  "-c")
                    # Always return main for current branch
                    echo "main"
                    ;;

                  "-l")
                    # Only list main for available branches
                    echo "main"
                    ;;

                  *)
                    ;;
                esac
              '';

              gamescopeSession =
                let
                  inherit (config.programs.steam.gamescopeSession) env args steamArgs;

                  setenvs = lib.concatMapAttrsStringSep " " (n: v: "-E ${n}=${v}") env;
                in
                  # Wrap gamescope on systemd-run command so that output is sent to system log
                  pkgs.writeShellScriptBin "gamescope-session" ''
                    systemd-run --user --collect --quiet --wait --unit=gamescope-session ${setenvs} \
                      gamescope ${lib.concatStringsSep " " args} -- steam ${lib.concatStringsSep " " steamArgs}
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
                steamos-select-branch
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

                  QT_IM_MODULE = "steam";
                  GTK_IM_MODULE = "Steam";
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
                    command = "gamescope-session";
                  };
                };
              };
            };
        };
    };
  };
}
