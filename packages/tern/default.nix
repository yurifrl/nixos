{ lib
, stdenv
, fetchurl
, makeDesktopItem
, copyDesktopItems
, autoPatchelfHook
, webkitgtk_4_1
, gtk3
, glib
, wayland
, mesa
, libxkbcommon
, pulseaudio
, pipewire
, linux-pam
, vulkan-loader
, libgcc
}:

stdenv.mkDerivation {
  pname = "tern";
  version = "0.9.50";

  # Upstream distributes via presigned URLs that expire, so the tarball is
  # vendored in this repo with Git LFS. It is fetched from GitHub's LFS media
  # endpoint, not read as a local path: flake fetches (`github:yurifrl/nixos`)
  # and plain CI checkouts only see the LFS pointer file.
  src = fetchurl {
    url = "https://media.githubusercontent.com/media/yurifrl/nixos/eca0817ff6611dfdd055d7b9d1e3797fb1a2a087/packages/tern/Tern-0.9.50-linux-x86_64.tar.gz";
    hash = "sha256-K+lB03uwHHoGbau2kUCdv5MAG+kjrE4qvGf76OlD6Xc=";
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

  # Direct DT_NEEDED is glibc-only, but the binary dlopens GUI/audio libs at
  # runtime; listing them here lets autoPatchelfHook bake a RUNPATH that
  # covers dlopen().
  buildInputs = [
    stdenv.cc.cc.lib
    libgcc
    webkitgtk_4_1
    gtk3
    glib
    wayland
    mesa
    libxkbcommon
    pulseaudio
    pipewire
    linux-pam
    vulkan-loader
  ];

  sourceRoot = "tern";

  installPhase = ''
    runHook preInstall
    install -Dm755 tern $out/bin/tern
    runHook postInstall
  '';

  meta = with lib; {
    description = "Tern app from stencil.so (vendored binary)";
    homepage = "https://docs.stencil.so/tern";
    license = licenses.unfree;
    platforms = [ "x86_64-linux" ];
    mainProgram = "tern";
  };
}
