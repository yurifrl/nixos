# Packages for the workstation agent stack, exposed as an overlay so both
# agents.nix (herdr) and herdr-phone.nix (herdr + herdr-phone) share one
# definition instead of duplicating it.
#
#   - herdr:        pinned prebuilt upstream Linux release (autoPatchelf'd).
#   - herdr-phone:  the remote-access relay built from our fork
#                   (github.com/yurifrl/herdr-phone). The React PWA (web/) is
#                   built with npm and embedded into the Go binary
#                   (internal/webui/generated), exactly as `make build` does.
{ inputs, ... }:
{
  nixpkgs.overlays = [
    (final: prev: {
      herdr = prev.stdenv.mkDerivation rec {
        pname = "herdr";
        version = "0.9.5";

        src = prev.fetchurl {
          url = "https://github.com/herdrdev/herdr/releases/download/v${version}/herdr-linux-x86_64";
          sha256 = "14d9e8bc8b4a9e0118d77c32266f76d461f09b40342eb23752960bd89f59929d";
        };

        dontUnpack = true;
        nativeBuildInputs = [ prev.autoPatchelfHook ];
        buildInputs = [ prev.stdenv.cc.cc.lib ];

        installPhase = ''
          runHook preInstall
          install -Dm755 $src $out/bin/herdr
          runHook postInstall
        '';

        meta = with prev.lib; {
          description = "herdr — terminal multiplexer for coding agents";
          homepage = "https://github.com/herdrdev/herdr";
          license = licenses.agpl3Plus;
          mainProgram = "herdr";
          platforms = [ "x86_64-linux" ];
        };
      };

      herdr-phone =
        let
          # flake.lock pins the fork and its source hash together.
          src = inputs.herdr-phone;
          version = (builtins.fromJSON (builtins.readFile "${src}/web/package.json")).version;

          # The PWA (web/) built to web/dist by `npm run build` (vite).
          web = prev.buildNpmPackage {
            pname = "herdr-phone-web";
            inherit version src;
            sourceRoot = "source/web";
            npmDepsHash = "sha256-LP0TnkPND9Z8E777pNFZ3queGDyi/5rvRCKBlQU/wjM=";
            installPhase = ''
              runHook preInstall
              cp -r dist "$out"
              runHook postInstall
            '';
          };
        in
        prev.buildGoModule {
          pname = "herdr-phone";
          inherit version src;
          passthru.web = web; # Allows nix-update to refresh npmDepsHash with vendorHash.
          vendorHash = "sha256-2L33WDYMmZdDnjU8bx1WvqXMw3XWJleWMv/GENDw5dE=";
          subPackages = [ "cmd/herdr-phone" ];
          env.CGO_ENABLED = "0";
          ldflags = [ "-s" "-w" ];

          # Embed the built frontend into the Go embed tree (internal/webui/generated),
          # mirroring scripts/embed-web.sh, before compilation. Without this the binary
          # only carries the placeholder shell and refuses to start a release serve.
          preBuild = ''
            cp -r ${web}/. internal/webui/generated/
          '';

          # The full suite is validated in the fork's CI / locally; the sandboxed
          # check phase would need network (JWKS) and the embed marker dance.
          doCheck = false;

          meta = with prev.lib; {
            description = "herdr-phone — remote-access relay + PWA for herdr";
            homepage = "https://github.com/yurifrl/herdr-phone";
            license = licenses.mit;
            mainProgram = "herdr-phone";
            platforms = [ "x86_64-linux" ];
          };
        };
    })
  ];
}
