{ lib
, stdenv
, fetchurl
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
  version = "0.9.3";

  # Upstream distributes via presigned URLs that expire, so the tarball is
  # vendored in this repo with Git LFS. It is fetched from GitHub's LFS media
  # endpoint, not read as a local path: flake fetches (`github:yurifrl/nixos`)
  # and plain CI checkouts only see the LFS pointer file.
  src = fetchurl {
    url = "https://media.githubusercontent.com/media/yurifrl/nixos/cf179693dc3c4ba6a904b8f135980fe5e276f6bb/packages/tern/Tern-0.9.3-linux-x86_64.tar.gz";
    hash = "sha256-20BUPgMWW04lK/rnsKovfwN6QrThqO/34hIdtNDHfXc=";
  };

  nativeBuildInputs = [ autoPatchelfHook ];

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
