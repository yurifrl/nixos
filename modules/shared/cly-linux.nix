# cly-linux: the one command for operating the Linux machines in this repo
# (the Linux-side companion of the personal `cly` CLI). `cly-linux` with no
# arguments lists what it can do on the machine at hand.
#
# Modules register their own commands next to the code that implements them:
#
#   programs.cly-linux.commands.<group>.<name> = {
#     description = "Shown in `cly-linux` help";
#     run = "${someScript}/bin/some-script";
#   };
#
# which becomes `cly-linux <group> <name> [args...]`. The group is a machine name
# (`cly-linux t480 upgrade`) or a topic shared by several machines
# (`cly-linux net check`).
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.programs.cly-linux;

  rows = lib.concatLists (
    lib.mapAttrsToList (
      group: commands:
      lib.mapAttrsToList (name: command: {
        usage = "${group} ${name}";
        inherit (command) description run;
      }) commands
    ) cfg.commands
  );

  width = lib.foldl' lib.max 0 (map (row: lib.stringLength row.usage) rows);
  pad = text: text + lib.fixedWidthString (width - lib.stringLength text) " " "";

  help = pkgs.writeText "cly-linux-help" ''
    cly-linux on ${config.networking.hostName}

    ${lib.concatMapStringsSep "\n" (row: "  cly-linux ${pad row.usage}   ${row.description}") rows}

    Anything after the command is passed through to it.
  '';

  cly-linux = pkgs.writeShellApplication {
    name = "cly-linux";
    text = ''
      case "''${1:-} ''${2:-}" in
      ${lib.concatMapStrings (row: ''
        "${row.usage}")
          shift 2
          exec ${row.run} "$@"
          ;;
      '') rows}
        " " | "help " | "-h " | "--help ")
          cat ${help}
          ;;
        *)
          echo "Unknown command: cly-linux $*"
          echo
          cat ${help}
          exit 1
          ;;
      esac
    '';
  };
in
{
  options.programs.cly-linux.commands = lib.mkOption {
    default = { };
    description = "Commands offered by `cly-linux`, as `<group>.<name>`.";
    type = lib.types.attrsOf (
      lib.types.attrsOf (
        lib.types.submodule {
          options = {
            description = lib.mkOption {
              type = lib.types.str;
              description = "One line shown in the help.";
            };
            run = lib.mkOption {
              type = lib.types.str;
              description = "Command line to execute; extra arguments are appended.";
            };
          };
        }
      )
    );
  };

  config.environment.systemPackages = [ cly-linux ];
}
