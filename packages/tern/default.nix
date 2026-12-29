{ lib
, stdenv
, fetchurl
, makeDesktopItem
, copyDesktopItems
, autoPatchelfHook
, wayland
, libxkbcommon
, linux-pam
, vulkan-loader
, libgcc
, libglvnd
, libxcb
, libpulseaudio
, webkitgtk_4_1
}:

let
  # Pin the exact stable build, including rebuilds of the same version.
  release = "1.0.7+20261229-042324-e66a2e0";
  sha256 = "b785dba718aa350cc7c2526124dd524a835c8f6735363b822bfdb25bdfa3bd32";
  parts = lib.splitString "+" release;
  version = lib.head parts;
  build = lib.last parts;
in
stdenv.mkDerivation {
  pname = "tern";
  inherit version;

  src = fetchurl {
    url = "https://dl.stencil.so/builds/tern/${build}/Tern-${version}-linux-x86_64.tar.gz";
    inherit sha256;
  };

  nativeBuildInputs = [ autoPatchelfHook copyDesktopItems ];

  # Launcher entry (wofi, Super+Space). The tarball ships no icon, so it uses
  # the theme's generic terminal icon.
  desktopItems = [
    (makeDesktopItem {
      name = "tern";
      desktopName = "Tern";
      genericName = "Terminal";
      comment = "Multiplexing terminal";
      exec = "tern";
      icon = "utilities-terminal";
      categories = [ "System" "TerminalEmulator" ];
      startupWMClass = "tern";
    })
  ];

  # Direct DT_NEEDED is glibc + libstdc++ only (buildInputs covers those).
  buildInputs = [
    stdenv.cc.cc.lib
    libgcc
  ];

  # The window, GL, input and audio libraries are dlopen()ed at runtime
  # (strings on the binary lists them). autoPatchelfHook only adds RUNPATH
  # entries for DT_NEEDED libs, so listing these in buildInputs was not
  # enough (Tern failed: "wayland library could not be loaded");
  # runtimeDependencies are added to RUNPATH unconditionally.
  runtimeDependencies = [
    wayland # libwayland-client, libwayland-egl
    libxkbcommon # libxkbcommon(-x11)
    libxcb
    libglvnd # libEGL, libGLESv2, libGL, libOpenGL
    vulkan-loader
    libpulseaudio # libpulse-simple
    linux-pam
    webkitgtk_4_1 # libwebkit2gtk-4.1: web-page panes (localhost previews etc.); the
                  # name is built at runtime, so strings-searching for .so names missed it
  ];

  sourceRoot = "tern";

  installPhase = ''
    runHook preInstall
    install -Dm755 tern $out/bin/tern
    runHook postInstall
  '';

  meta = with lib; {
    description = "Tern app from stencil.so";
    homepage = "https://docs.stencil.so/tern";
    license = licenses.unfree;
    platforms = [ "x86_64-linux" ];
    mainProgram = "tern";
  };
}
