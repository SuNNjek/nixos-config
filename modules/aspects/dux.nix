{
  den,
  lib,
  ...
}:
let
  getThemeCfg =
    pkgs:
    {
        theme = {
          package = pkgs.adw-gtk3;
          name = "adw-gtk3-dark";
        };

        cursorTheme = {
          package = pkgs.bibata-cursors;
          name = "Bibata-Modern-Ice";
          size = 24;
        };

        iconTheme = {
          package = pkgs.vimix-icon-theme;
          name = "Vimix-dark";
        };

        extraCss = ''
          @import url("dank-colors.css");
        '';
    };
in
{
  den.aspects.dux = {
    includes = with den.aspects; [
      matugen
    ];

    nixos =
      { pkgs, ... }:
      let
        themeCfg = getThemeCfg pkgs;
        inherit (themeCfg) cursorTheme;
      in
      {
        environment.sessionVariables = {
          XDG_DATA_DIRS = [ "${cursorTheme.package}/share" ];
          XCURSOR_PATH = [ "${cursorTheme.package}/share/icons" ];
        };

        programs = {
          dux-shell = {
            enable = true;

            systemd = {
              enable = true;
              restartIfChanged = true;
            };
          };

          dux-search = {
            enable = true;

            systemd = {
              enable = true;
            };
          };
        };
      };

    homeManager =
      { config, pkgs, ... }:
      let
        themeCfg = getThemeCfg pkgs;
        inherit (themeCfg) theme cursorTheme iconTheme extraCss;

        tomlFormat = pkgs.formats.toml { };
      in
      {
        home = {
          packages = with pkgs; [
            pywalfox-native

            roboto
            roboto-slab
            nerd-fonts.roboto-mono
          ];

          pointerCursor = cursorTheme // {
            enable = true;
          };
        };

        programs = {
          kitty.extraConfig = ''
            include dank-theme.conf
            include dank-tabs.conf
          '';

          niri.config =
            let
              dmsFiles = [
                "alttab"
                "binds"
                "colors"
                "cursor"
                "layout"
                "outputs"
                "windowrules"
                "wpblur"
              ];
            in
            {
              _children = lib.map (file: {
                include = {
                  _args = [ "dms/${file}.kdl" ];
                  _props.optional = true;
                };
              }) dmsFiles;
            };
        };

        services = {
          cliphist.enable = true;

          xembed-sni-proxy = {
            enable = true;
            package = pkgs.xembed-sni-proxy;
          };
        };

        wayland.windowManager.hyprland.settings.source = [
          "~/.config/hypr/dms/outputs.conf"
          "~/.config/hypr/dms/colors.conf"
          "~/.config/hypr/dms/cursor.conf"
          "~/.config/hypr/dms/layout.conf"
        ];

        gtk = {
          enable = true;
          inherit theme cursorTheme iconTheme;

          gtk3 = { inherit extraCss; };
          gtk4 = { inherit extraCss theme; };
        };

        qt = {
          enable = true;
          platformTheme = {
            name = "qtct";
            package = with pkgs; [
              libsForQt5.qt5ct
              qt6Packages.qt6ct
            ];
          };
        };

        fonts.fontconfig = {
          enable = true;

          defaultFonts = {
            sansSerif = [ "Roboto" ];
            serif = [ "Roboto Slab" ];
            monospace = [ "RobotoMono Nerd Font Mono" ];
          };
        };

        xdg.cacheFile."wal/colors.json".source =
          config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/.cache/wal/dank-pywalfox.json";

        xdg.configFile."danksearch/config.toml" = {
          source = tomlFormat.generate "dsearch.config.toml" {
            indexPaths = [
              {
                path = config.xdg.userDirs.pictures;
                max_depth = 0;
                extract_exif = true;
              }
            ];
          };
        };
      };

    provides = {
      greeter = {
        nixos =
          { pkgs, ... }:
          let
            themeCfg = getThemeCfg pkgs;
            inherit (themeCfg) cursorTheme;
          in
          {
            services.displayManager.dux-greeter = {
              enable = true;

              compositor = {
                # Use hyprland by default
                name = lib.mkDefault "hyprland";
                customConfig = lib.mkDefault ''
                  env = HYPRCURSOR_THEME,${cursorTheme.name}
                  env = XCURSOR_THEME,${cursorTheme.name}

                  env = HYPRCURSOR_SIZE,${toString cursorTheme.size}
                  env = XCURSOR_SIZE,${toString cursorTheme.size}

                  animations {
                    enabled = false
                  }

                  input {
                    kb_layout = de
                  }

                  misc {
                    disable_hyprland_logo = true
                  }

                  ecosystem {
                    no_update_news = true
                    no_donation_nag = true
                  }

                  monitor = desc:Dell Inc. DELL U2724DE 6QZ59P3,highres,0x0,1
                  monitor = desc:Dell Inc. DELL P2225H DNWN504,highres,auto-right,1,transform,3
                  monitor = ,highres,auto,1

                  workspace = 1, m:desc:Dell Inc. DELL U2724DE 6QZ59P3, default:true
                '';
              };
            };
          };
      };

      greeter-user = {
        includes = [
          ({ user, host, ... }: {
            nixos.services.displayManager.dux-greeter.configHome = "/home/${user.userName}";
          })
        ];
      };
    };
  };
}
