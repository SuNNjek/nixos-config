{ lib, den, ... }:
{
  # user aspect
  den.aspects.robin = {
    includes = lib.concatLists [
      # Batteries
      (with den.batteries; [
        define-user
        primary-user

        (user-shell "zsh")
        (initial-password "changeMe")
      ])

      # Aspects
      (with den.aspects; [
        fastfetch
        vesktop
        gpg
      ])
    ];

    homeManager =
      { config, ... }:
      {
        home = {
          # https://bsky.app/profile/did:plc:43ey5nriinynnee56k2tvild/post/3lobsiqxf5c2q
          file.".face".source = ./buizel.png;
          shell.enableZshIntegration = true;
        };

        programs = {
          starship.enable = true;

          zsh = {
            enable = true;
            dotDir = config.home.homeDirectory;

            autosuggestion.enable = true;
            syntaxHighlighting.enable = true;

            defaultKeymap = "emacs";
          };

          gpg.enable = true;

          nh = {
            enable = true;
            flake = "${config.home.homeDirectory}/git/nixos-config";
          };

          git = {
            settings = {
              user = {
                name = "Sunner";
                email = "sunnerlp@gmail.com";
              };

              alias = {
                st = "status";
                ds = "diff --staged";
                unstage = "restore --staged";
              };

              pull.rebase = true;
            };

            signing = {
              signByDefault = true;
              key = "068C46171236B7AD"; # Needs to be imported
            };
          };
        };
      };

      provides = {
        to-hosts = {
          includes = [
            den.aspects.dux._.greeter-user
          ];
        };
      };
  };
}
