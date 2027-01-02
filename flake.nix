{
  # Declare the inputs/dependencies
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    # Sunshine v2026.914.233613 (GHSA-fp6g-27w5-489j high-severity Linux fix):
    # the host's pinned nixpkgs still ships 2025.924, so the stream host is
    # built from this dedicated pin (sunshine bumped @ 67d12d232 + darwin fix).
    nixpkgs-sunshine.url = "github:NixOS/nixpkgs/afb7b9cc986db0f0e838a5a4e7fa63d19acaa983";
    # Lutris 0.5.22 (the host's pinned nixpkgs ships 0.5.19; Lutris itself
    # demands >= 0.5.22 for the Battle.net installer flows).
    nixpkgs-lutris.url = "github:NixOS/nixpkgs/5a58e4223f2b67e5e227577aa1f10e51b9e71104";
    # The t480 laptop tracks the newest nixos-unstable on its own pin, so
    # bumping it (`nix flake update nixpkgs-t480`) never moves the servers or
    # the workstation, which stay on the `nixpkgs` pin above.
    nixpkgs-t480.url = "github:NixOS/nixpkgs/nixos-unstable";
    nixos-hardware.url = "github:NixOS/nixos-hardware";
    deploy-rs.url = "github:serokell/deploy-rs";
    cly.url = "github:yurifrl/cly";
    herdr-phone = {
      url = "github:yurifrl/herdr-phone";
      flake = false;
    };
    # tk features land on main before an upstream release.
    tasks = {
      url = "github:NSXBet/tasks/main";
      flake = false;
    };
    # DUCCS is built from main: it has no published release to package.
    duccs = {
      url = "github:yurifrl/duccs/main";
      flake = false;
    };
    # Reproducibly builds tk and DUCCS from their Bun source and lockfile.
    bun2nix.url = "github:nix-community/bun2nix";
    bun2nix.inputs.nixpkgs.follows = "nixpkgs-t480";
    # Driver for the t480 fingerprint reader (06cb:009a), used by
    # modules/t480/fingerprint.nix. Not following nixpkgs on purpose: the flake
    # only supports NixOS stable, so its drivers build on its own 24.11 pin.
    nixos-06cb-009a-fingerprint-sensor.url = "github:ahbnr/nixos-06cb-009a-fingerprint-sensor?ref=24.11";
    # Native WoW / Battle.net launcher, installed only in the t480-steam
    # variant (modules/t480/extras/steam.nix). Built from source on the
    # laptop's own nixpkgs pin.
    lightforge.url = "github:LightforgeProject/lightforge";
    lightforge.inputs.nixpkgs.follows = "nixpkgs-t480";
    # Rex (superlogical.com/rex), the terminal multiplexer: prebuilt, unfree,
    # stable channel. flake.lock pins the release; `nix flake update rex` moves
    # to the newest. Used by modules/t480/rex.nix.
    rex.url = "https://pkgs.superlogical.com/rex/nix/stable.tar.gz";
    rex.inputs.nixpkgs.follows = "nixpkgs-t480";
  };

  # Define the system configuration
  outputs = { self, nixpkgs, deploy-rs, ... } @ inputs: 
    let
      # need to run deploy path:.#
      config = builtins.fromJSON (builtins.readFile ./deploy.json);

      # A t480 system named after its flake output: the base laptop
      # (configuration-t480.nix) plus optional extras.
      mkT480 = name: extras: inputs.nixpkgs-t480.lib.nixosSystem {
        system = "x86_64-linux";
        specialArgs = {
          inherit inputs;
          nixpkgs = inputs.nixpkgs-t480;
        };
        modules = [
          ./configuration-t480.nix
          { t480.variant = name; }
        ] ++ extras;
      };
    in {
    packages.x86_64-linux = import ./packages {
      pkgs = import nixpkgs {
        system = "x86_64-linux";
        # Tern is part of the shared image. Keep package checks pure.
        config.allowUnfreePredicate = pkg: nixpkgs.lib.getName pkg == "tern";
      };
      inherit inputs;
    };

    nixosConfigurations = {
      # Gatus monitoring server configuration
      gatus = nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        specialArgs = {
          inherit inputs nixpkgs;
        };
        modules = [
          ./configuration-gatus.nix
          ./hardware.nix
        ];
      };

      # Foundry VTT server configuration
      foundry = nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        specialArgs = {
          inherit inputs nixpkgs;
        };
        modules = [
          ./configuration-foundry.nix
          ./hardware.nix
        ];
      };

      # Workstation dev VM (Proxmox). Brings its own Proxmox hardware/image
      # module, so ./hardware.nix (DigitalOcean) is intentionally omitted.
      # qcow2 build target:
      #   nix build .#nixosConfigurations.workstation.config.system.build.proxmoxImage
      workstation = nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        specialArgs = {
          inherit inputs nixpkgs;
        };
        modules = [
          ./configuration-workstation.nix
        ];
      };

      # ThinkPad T480 laptop (Hyprland), built from the `nixpkgs-t480` pin.
      # Installer (ISO + netboot) build target:
      #   nix build .#nixosConfigurations.t480.config.system.build.installerRelease
      t480 = mkT480 "t480" [ ];

      # The t480 plus Steam. Not in the base image (the installer and fresh
      # installs use `t480`). Switch to it with `task steam:install`, back with
      # `task steam:uninstall`; later rebuilds keep whichever one is running
      # (modules/t480/variant.nix).
      t480-steam = mkT480 "t480-steam" [ ./modules/t480/extras/steam.nix ];
    };

    deploy = {
      nodes = {
        # Gatus monitoring node
        gatus = {
          hostname = config.nodes.gatus.tailscaleHostname;
          profiles.system = {
            path = deploy-rs.lib.x86_64-linux.activate.nixos self.nixosConfigurations.gatus;
            sshUser = "root";
            remoteBuild = true;
          };
        };

        # Foundry VTT node (rpg)
        foundry = {
          hostname = config.nodes.foundry.tailscaleHostname;
          profiles.system = {
            path = deploy-rs.lib.x86_64-linux.activate.nixos self.nixosConfigurations.foundry;
            sshUser = "root";
            remoteBuild = true;
          };
        };
      };
    };

    checks = builtins.mapAttrs (system: deployLib: deployLib.deployChecks self.deploy) deploy-rs.lib;

    devShells.x86_64-linux.default = nixpkgs.legacyPackages.x86_64-linux.mkShell {
      buildInputs = with nixpkgs.legacyPackages.x86_64-linux; [ openssh ];
      shellHook = ''
        echo "Adding nodes to known_hosts..."
        ssh-keyscan -t ed25519 ${config.nodes.gatus.tailscaleHostname} >> ~/.ssh/known_hosts 2>/dev/null || echo "Could not reach gatus"
        ssh-keyscan -t ed25519 ${config.nodes.foundry.tailscaleHostname} >> ~/.ssh/known_hosts 2>/dev/null || echo "Could not reach rpg"
      '';
    };
  };
}
