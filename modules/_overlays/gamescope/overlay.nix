final: prev:
let
  inherit (prev.lib)
    pipe
    readDir
    filterAttrs
    mapAttrsToList
  ;
in {
  gamescope = prev.gamescope.overrideAttrs (old: {
    patches = (old.patches or []) ++ (pipe (readDir ./patches) [
      (filterAttrs (n: v: v == "regular"))
      (mapAttrsToList (n: v: ./patches/${n}))
    ]);
  });
}
