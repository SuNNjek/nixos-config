{
  lib,
  stdenv,
  cmake,
  pkg-config,
  kdePackages,
  libxcb,
  libxcb-image,
  libxcb-util,
  libxcb-wm,
  libxtst,
  writeText,
}:
let
  pname = "xembed-sni-proxy";
  plasma = kdePackages.plasma-workspace;

  xembedSniProxyCmake = writeText "xembed-sni-proxy-CMakeLists.txt" (
    import ./cmake.nix { inherit (plasma) version; }
  );
in
stdenv.mkDerivation {
  inherit pname;
  inherit (plasma) src version;

  sourceRoot = "plasma-workspace-${plasma.version}/${pname}";

  postPatch = ''
    cp ${xembedSniProxyCmake} CMakeLists.txt
  '';

  nativeBuildInputs = [
    cmake
    pkg-config
    kdePackages.extra-cmake-modules

    kdePackages.wrapQtAppsHook
  ];

  buildInputs = with kdePackages; [
    qtbase
    kcoreaddons
    kcrash
    kdbusaddons
    kwindowsystem
  ] ++ [
    libxcb
    libxcb-image
    libxcb-util
    libxcb-wm
    libxtst
  ];

  meta = {
    description = "XEmbed SNI proxy";
    mainProgram = "xembedsniproxy";
    platforms = lib.platforms.linux;
  };
}
