# Cloudflare Tunnel for the workstation's dev apps.
#
# NO HOSTS RIGHT NOW: the ingress is empty and every request gets a 404.
# The tunnel used to front herdr / board-games / tilt / incidents-admin on
# *.syscd.space. That domain was repurposed as the cluster's tailnet-only
# domain (it replaced the lapsed .tech one), so those hosts were removed until
# the workstation apps get a new home.
#
# The connector runs HERE, on the VM, next to the apps it fronts, and dials
# them over loopback. This is the same host-level pattern as
# modules/foundry/cloudflared.nix and modules/gatus/cloudflared.nix -- the
# connector belongs with the origin, not in the cluster. Running it in-cluster
# would add a needless cluster->LAN->VM hop and, worse, tie "reach my VM app"
# to cluster health (a single NotReady node took the whole path down).
#
# Tunnel: syscd-apps (dedicated, isolated from the nixos-1 *.syscd.live SPOF).
# DNS: none. A host needs a proxied CNAME -> <tunnelId>.cfargotunnel.com and a
#      matching entry in the ingress below.
#
# Credentials: /etc/cloudflared/tunnel.json is seeded from 1Password
# (workstation item, CLOUDFLARED_TUNNEL_JSON field) by the box's provisioning,
# exactly like /etc/tailscale/authkey. cloudflared waits for the file to exist.
{ config, lib, pkgs, ... }:
let
  tunnelId = "c8196d6d-a1b8-4e80-9f7b-c06450e462a2";
  credentialsFile = "/etc/cloudflared/tunnel.json";
in
{
  users.users.cloudflared = {
    isSystemUser = true;
    group = "cloudflared";
  };
  users.groups.cloudflared = { };

  system.activationScripts.workstationCloudflaredPerms = ''
    mkdir -p /etc/cloudflared
    chmod 755 /etc/cloudflared
    chmod 640 ${credentialsFile} || true
  '';

  services.cloudflared = {
    enable = true;
    tunnels.${tunnelId} = {
      inherit credentialsFile;
      ingress = { };
      default = "http_status:404";
    };
  };

  systemd.services."cloudflared-tunnel-${tunnelId}" = {
    unitConfig.ConditionPathExists = credentialsFile;
    serviceConfig = {
      Restart = "on-failure";
      RestartSec = "10s";
    };
  };
}
