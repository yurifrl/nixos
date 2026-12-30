# beads (bd): AI-agent issue tracker — pinned prebuilt upstream Linux release.
# Same pattern as herdr: fetch the release tarball, extract the binary.
{ ... }:
{
  nixpkgs.overlays = [
    (final: prev: {
      beads = prev.stdenv.mkDerivation rec {
        pname = "beads";
        version = "1.5.0";

        src = prev.fetchurl {
          url = "https://github.com/gastownhall/beads/releases/download/v${version}/beads_${version}_linux_amd64.tar.gz";
          sha256 = "a228b6b53687bc4cf20b4af9b6519d8dec2e0032ca22715f6f9a1a0bdcccaffb";
        };

        sourceRoot = ".";
        nativeBuildInputs = [ prev.autoPatchelfHook ];
        buildInputs = [ prev.stdenv.cc.cc.lib ];

        installPhase = ''
          runHook preInstall
          install -Dm755 bd $out/bin/bd
          runHook postInstall
        '';

        meta = with prev.lib; {
          description = "beads — AI-agent issue tracker";
          homepage = "https://github.com/gastownhall/beads";
          license = licenses.mit;
          mainProgram = "bd";
          platforms = [ "x86_64-linux" ];
        };
      };
    })
  ];
}
