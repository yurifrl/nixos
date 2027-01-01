{ lib, callPackage, rustPlatform, cargo-tauri, pkg-config, wrapGAppsHook3, fetchurl, duccs }:

let
  inherit (duccs) src;
  shell = "apps/desktop/src-tauri";
  # What the shell needs from the system, as upstream declares it.
  runtime = callPackage "${src}/packaging/nix/desktop-runtime.nix" { };

  # A flake input holds Git LFS pointers, not the files. Each pointer names its
  # file by hash, so the icons follow the source with nothing to update here.
  icons = lib.filter (lib.hasSuffix ".png") (lib.importJSON "${src}/${shell}/tauri.conf.json").bundle.icon;
  fetchLfs = path: fetchurl {
    name = lib.strings.sanitizeDerivationName (baseNameOf path);
    url = "https://media.githubusercontent.com/media/yurifrl/duccs/${src.rev}/${lib.escapeURL path}";
    sha256 = lib.head (builtins.match ".*oid sha256:([0-9a-f]{64}).*" (builtins.readFile "${src}/${path}"));
  };
in
rustPlatform.buildRustPackage {
  pname = "ducc-desktop";
  inherit (duccs) version;
  inherit src;
  sourceRoot = "source/${shell}";
  cargoLock.lockFile = "${src}/${shell}/Cargo.lock";

  nativeBuildInputs = [ cargo-tauri.hook pkg-config wrapGAppsHook3 ];
  buildInputs = runtime.libraries;

  postPatch = lib.concatMapStrings (icon: ''
    cp ${fetchLfs "${shell}/${icon}"} ${lib.escapeShellArg icon}
  '') icons;

  # Upstream's updater stays off: a build without its settings follows no feed.
  tauriBuildFlags = [ "--config" (builtins.toJSON { mainBinaryName = "ducc-desktop"; }) ];

  # The shell finds the core from its own program.
  postInstall = ''
    mkdir -p "$out/share/ducc"
    ln -s ${duccs.core} "$out/share/ducc/core"
  '';

  meta = duccs.meta // {
    description = "Ducks Under Central Command: the desktop app";
    mainProgram = "ducc-desktop";
  };
}
