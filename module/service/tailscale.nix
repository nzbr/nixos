# See also: https://tailscale.com/blog/nixos-minecraft/

{ config, lib, pkgs, ... }:
with builtins; with lib; {
  options.nzbr.service.tailscale = with types; {
    enable = mkEnableOption "Tailscale";
    exit = mkBoolOpt false;
    cert = mkEnableOption "Tailscale TLS certificate";
  };

  config =
    let
      cfg = config.nzbr.service.tailscale;
      tailscale = "${config.services.tailscale.package}/bin/tailscale";
    in
    mkIf cfg.enable {

      services.tailscale = {
        enable = true;
      };

      environment.systemPackages = [
        config.services.tailscale.package
      ];

      systemd = {

        services = {
          tailscale-cert = mkIf cfg.cert rec {
            description = "Tailscale TLS certificate";

            requires = [ "tailscale-up.service" ];
            after = requires;
            wantedBy = [ "tailscale.target" ];

            serviceConfig.Type = "oneshot";
            script = ''
              mkdir -p /run/tailscale

              DOMAIN=$(${tailscale} status --json | ${pkgs.jq}/bin/jq -r '.Self.DNSName' | ${pkgs.gnused}/bin/sed 's/\.$//')
              CERT_DIR=/var/lib/tailscale/certs

              ${tailscale} cert --cert-file $CERT_DIR/.tailscale.crt --key-file $CERT_DIR/.tailscale.key $DOMAIN
              mv -f $CERT_DIR/.tailscale.crt $CERT_DIR/tailscale.crt
              mv -f $CERT_DIR/.tailscale.key $CERT_DIR/tailscale.key

              chown -R root:tailscale $CERT_DIR $CERT_DIR/..
              chmod -R 640 $CERT_DIR
              chmod g+rx $CERT_DIR $CERT_DIR/..
            '';
          };

        };

        timers.tailscale-cert-renew = mkIf cfg.cert {
          wantedBy = [ "timers.target" ];
          partOf = [ "tailscale-cert.service" ];
          timerConfig.OnCalendar = "*-*-01 06:00:00";
        };

        targets.tailscale = {
          description = "Tailscale";

          wants = [ "tailscale.service" ];
          wantedBy = [ "multi-user.target" ];
        };
      };

      users.groups.tailscale = { };

      networking.firewall = {
        checkReversePath = "loose";
        trustedInterfaces = [ config.services.tailscale.interfaceName ];
        allowedUDPPorts = [ config.services.tailscale.port ];
      };
    };
}
