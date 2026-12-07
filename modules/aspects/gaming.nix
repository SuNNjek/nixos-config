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

    provides = {
      boot-into-steam =
        userName:
        { host, ... }:
        {
          nixos =
            { lib, pkgs, ... }:
            let
              sessionSelect = pkgs.writeShellScriptBin "steamos-session-select" ''
                steam -shutdown
              '';

              gamescopeSession = pkgs.writeShellScriptBin "gamescope-session" ''
                export STEAM_ENABLE_VOLUME_HANDLER=1
                export STEAM_ENABLE_CEC=1
                export GAMESCOPE_NVIDIA_GBM_SCANOUT=1

                systemctl --user start steam-gamescope-session.target
                gamescope --mangoapp --steam -- steam -tenfoot -steamos3 -pipewire-dmabuf &>/dev/null
                systemctl --user stop steam-gamescope-session.target
              '';

              gamescopeSessionFile =
                (pkgs.writeTextDir "share/wayland-sessions/steam.desktop" ''
                  [Desktop Entry]
                  Name=Steam
                  Comment=A digital distribution platform
                  Exec=${lib.getExe gamescopeSession}
                  Type=Application
                '').overrideAttrs
                  (_: {
                    passthru.providedSessions = [ "steam" ];
                  });

              niriConfig = pkgs.writeText "niri-config.kdl" ''
                input {
                  touchpad {
                    tap
                    natural-scroll
                  }
                }

                hotkey-overlay {
                  skip-at-startup
                }

                cursor {
                  xcursor-theme "Bibata-Modern-Ice"
                  xcursor-size 24
                }
              '';
            in
            {
              environment.systemPackages = [ sessionSelect ];

              systemd.user.targets.steam-gamescope-session = {
                description = "Steam (gamescope) session";
                bindsTo = ["graphical-session.target"];
                wants = ["graphical-session-pre.target"];
                after = ["graphical-session-pre.target"];
              };

              systemd.services.display-manager.environment = {
                QT_IM_MODULE = "qtvirtualkeyboard";
              };

              services = {
                displayManager = {
                  sessionPackages = [ gamescopeSessionFile ];

                  defaultSession = "steam";
                  autoLogin = {
                    enable = true;
                    user = userName;
                  };

                  sddm = {
                    enable = true;
                    wayland.enable = true;

                    extraPackages = with pkgs.kdePackages; [
                      qtvirtualkeyboard
                    ];

                    settings = {
                      General = {
                        InputMethod = "qtvirtualkeyboard";
                      };

                      Theme = {
                        CursorTheme = "Bibata-Modern-Ice";
                        CursorSize = 24;
                        EnableAvatars = true;
                      };

                      Wayland.CompositorCommand = "${lib.getExe pkgs.niri} -c ${niriConfig}";

                      X11 = {
                        CursorTheme = "Bibata-Modern-Ice";
                        CursorSize = 24;
                      };
                    };
                  };
                };
              };
            };

          homeManager =
            { lib, ... }:
            {
              programs.mangohud.enableSessionWide = lib.mkForce false;
            };
        };
    };
  };
}
