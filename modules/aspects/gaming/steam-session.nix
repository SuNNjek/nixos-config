{ ... }:
{
  den.aspects.gaming.provides = {
    steam-session =
      { host }:
      {
        nixos =
          { config, lib, pkgs, ... }:
          let
            steamosScripts = pkgs.stdenv.mkDerivation {
              name = "steamos-scripts";
              src = ./scripts;
              installPhase = "install -D -m 755 -t $out/bin $src/*";
            };

            gamescopeSession =
              let
                inherit (config.programs.steam.gamescopeSession) env args steamArgs;

                setenvs = lib.concatMapAttrsStringSep " " (n: v: "-E ${n}=${v}") env;
              in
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
              steamosScripts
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
}
