{ lib
, stdenvNoCC
, fetchurl
}:

stdenvNoCC.mkDerivation rec {
  pname = "tasks";
  # The upstream `nightly` release is their build channel for pushes to main.
  # This is the newest published nightly (f863d3281c3bf06ecfbd647b316dd4fc2dec4eb4).
  version = "nightly-20261017";

  src = fetchurl {
    url = "https://github.com/NSXBet/tasks/releases/download/nightly/tk-linux-x64";
    hash = "sha256-MiNB0Kk4Lew59mtvzcwltOQG/eqby4u3aEj5E7BYA08=";
  };

  dontUnpack = true;
  # `tk` is a Bun-compiled executable with an embedded application payload.
  # patchelf changes its layout and makes the payload unreadable; the T480's
  # nix-ld module supplies the dynamic linker and glibc at runtime instead.

  installPhase = ''
    runHook preInstall
    install -Dm755 "$src" "$out/bin/tk"
    runHook postInstall
  '';

  meta = {
    description = "Local-first issue tracker with dependency chains";
    homepage = "https://github.com/NSXBet/tasks";
    license = lib.licenses.mit;
    mainProgram = "tk";
    platforms = [ "x86_64-linux" ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
