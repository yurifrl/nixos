# Custom package collection
{ pkgs ? import <nixpkgs> {}, inputs ? null }:

{
  # Add your custom packages here
  # Example:
  # my-package = pkgs.callPackage ./my-package {};

  # Cowsay version wrapper
  cowsay-version = pkgs.callPackage ./cowsay-version {
    inherit (pkgs) writeShellScriptBin cowsay;
  };
  
  # Gatus - Developer-oriented status page
  gatus = pkgs.callPackage ./gatus {};

  # Tern - stencil.so app
  tern = pkgs.callPackage ./tern {};

  # Gortex - code intelligence MCP server (static release tarball)
  gortex = pkgs.callPackage ./gortex {};

  codex = pkgs.callPackage ./codex {};
} // pkgs.lib.optionalAttrs (inputs != null) (rec {
  tasks = pkgs.callPackage ./tasks {
    src = inputs.tasks;
    bun2nix = inputs.bun2nix.packages.${pkgs.stdenv.hostPlatform.system}.default;
  };
  duccs = pkgs.callPackage ./duccs {
    src = inputs.duccs;
    bun2nix = inputs.bun2nix.packages.${pkgs.stdenv.hostPlatform.system}.default;
  };
  duccs-desktop = pkgs.callPackage ./duccs/desktop.nix { inherit duccs; };
})
