{ den, ... }:
let
  inherit (den.lib.policy) deliver;

  description = ''
    Sets the initial password for the current user.
  '';

  # Doing it this way allows setting the initial password in the nixos class from a user aspect
  hostSettings =
    password:
    { host, user, ... }:
    deliver {
      to = "nixos";
      from.module =
        { ... }:
        {
          users.users.${user.userName} = {
            initialPassword = password;
          };
        };
    };

  userToHostContext =
    password:
    { host, user, ... }:
    {
      name = "user-initial-password(${user.userName}@${host.name})";
      inherit description;
      includes = [
        {
          __isPolicy = true;
          name = "user-initial-password";
          fn = (hostSettings password);
        }
      ];
    };
in
{
  den.batteries.initial-password = userToHostContext;
}
