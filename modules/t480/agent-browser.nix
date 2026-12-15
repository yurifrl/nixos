# agent-browser: browser automation CLI for AI agents (skill:
# ~/.agents/skills/agent-browser). It drives Chromium over CDP. It is pointed
# at the nixpkgs Chromium (installed in ./desktop.nix), because the Chrome
# `agent-browser install` downloads is a generic Linux binary NixOS can't run.
{ pkgs, ... }:
{
  environment.systemPackages = [ pkgs.agent-browser ];

  environment.sessionVariables.AGENT_BROWSER_EXECUTABLE_PATH = "${pkgs.chromium}/bin/chromium";
}
