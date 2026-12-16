# Rex (https://www.superlogical.com/rex), the multiplexer, as a personal server:
# it runs as yuri, in a systemd user service, so the Mac's Rex app reaches this
# laptop over SSH (`ssh://yuri@t480`) and sessions are yuri's own. Rex's NixOS
# module only offers a shared server as a separate `rex` account, or a root
# login server, so this mirrors the personal server from Rex's home-manager
# module (its flake: home-manager-module.nix) instead.
#
# The server starts at login and stops at logout. To keep it running while
# logged out: `loginctl enable-linger`.
{ inputs, pkgs, lib, ... }:
let
  rex = inputs.rex.packages.${pkgs.stdenv.hostPlatform.system}.rex;
in
{
  # The rex command, plus its xterm-rex terminfo entry (share/terminfo).
  environment.systemPackages = [ rex ];

  # Hosts without the xterm-rex entry get TERM=xterm-256color over ssh from a
  # Rex terminal. NixOS ignores /etc/ssh/ssh_config.d, so include it here, last.
  programs.ssh.extraConfig = lib.mkAfter ''
    Include ${rex}/share/rex/ssh_config.d/50-rex.conf
  '';

  systemd.user.services.rex = {
    description = "Rex Server";
    documentation = [ "https://superlogical.com" ];
    wantedBy = [ "default.target" ];
    after = [ "network-online.target" ];
    # A restart ends every session; keep the running server across rebuilds.
    # `systemctl --user restart rex` picks up a new version when convenient.
    restartIfChanged = false;
    environment = {
      TERMINFO_DIRS = "${rex}/share/terminfo:";
      GODEBUG = ""; # Go refuses to start on a removed GODEBUG value
      REX_CGROUP_DELEGATED = "1"; # matches Delegate below
    };
    serviceConfig = {
      Type = "notify";
      NotifyAccess = "main";
      # No --listen/--state-dir: same socket as every `rex` command, so
      # `rex server status` finds it and no second server starts.
      ExecStart = "${lib.getExe rex} server run";
      Restart = "on-failure";
      RestartSec = "5s";
      KillMode = "mixed"; # SIGTERM the server only; it saves sessions first
      OOMPolicy = "continue";
      OOMScoreAdjust = 0;
      Delegate = true;
      DelegateSubgroup = "server";
    };
  };
}
