{ config, lib, pkgs, modulesPath, inputs, ... }:
with builtins; with lib;
let
  cfg = config.nzbr.boot.remoteUnlock;
in
{
  options.nzbr.boot.remoteUnlock = with types; {
    enable = mkEnableOption "SSH Remote unlock";
    tailscale = mkEnableOption "Tailscale support";
    luks = mkOption {
      default = true;
      type = bool;
    };
    zfs = mkOption {
      default = [ ];
      type = listOf str;
    };
  };

  config = mkIf cfg.enable {
    assertions = [
      {
        assertion = config.networking.useNetworkd;
        message = "Remote unlock requires systemd-networkd";
      }
    ];
    boot.initrd = {
      secrets = {
        "/etc/pushbulletKey" = config.nzbr.assets.pushbulletKey;
      } // optionalAttrs cfg.tailscale {
        "/var/lib/tailscale/tailscaled.state" = "/var/lib/tailscale/tailscaled.state";
      };
      kernelModules = mkIf cfg.tailscale [ "tun" "nf_tables" "nft_compat" ];
      network = {
        enable = true;
        ssh = {
          enable = true;
          port = 22;
          authorizedKeys = config.users.users.root.openssh.authorizedKeys.keys;
          hostKeys = [
            "/etc/ssh/ssh_host_rsa_key"
            "/etc/ssh/ssh_host_mldsa44_ed25519_key"
          ];
          extraConfig = ''
            HostKeyAlgorithms -*ssh-ed25519*,*nistp256*
            PubkeyAcceptedAlgorithms -*ssh-ed25519*,*nistp256*
            RequiredRSASize 3072
          '';
        };
      };
      systemd = {
        packages = optional cfg.tailscale config.services.tailscale.package;
        storePaths = optional cfg.tailscale config.services.tailscale.package;
        extraBin = {
          busybox = "${pkgs.busybox}/bin/busybox";
          tailscale = mkIf cfg.tailscale "${config.services.tailscale.package}/bin/tailscale";
        } // (
          let
            busyboxBins = readDir "${pkgs.busybox}/bin";
            coreutilsBins = readDir "${pkgs.coreutils}/bin";
          in
          mapAttrs
            (n: v: mkDefault "${pkgs.busybox}/bin/${n}")
            (removeAttrs
              busyboxBins
              (attrNames coreutilsBins)
            )
        );
        contents = {
          "/etc/ssl/certs/ca-certificates.crt".source = pkgs.runCommand "ca-bundle.crt" { } "cp ${pkgs.cacert}/etc/ssl/certs/ca-bundle.crt $out";
          "/var/empty/.profile".text = concatStringsSep "\n" (
            [
              "export PS1='[\\h initrd \\w]\\$'"
              "journalctl --boot --no-pager --output=short-monotonic _TRANSPORT=kernel + _PID=1"
            ]
            ++ optional cfg.luks "cryptsetup-askpass"
            ++ map (vol: "zfs load-key ${vol} && systemctl restart zfs-import-${vol}.service") cfg.zfs
          );
        };
        services.tailscaled = mkIf cfg.tailscale {
          wantedBy = [ "sshd.service" ];
          before = [ "sshd.service" ];
          wants = [ "network-online.target" ];
          after = [ "network-online.target" ];
          path = [ pkgs.iptables ];
          serviceConfig.Environment = config.systemd.services.tailscaled.serviceConfig.Environment;
        };
        services.remote-unlock-notify = {
          wantedBy = [ "sshd.service" ];
          before = [ "sshd.service" ];
          wants = [ "network-online.target" ];
          after = [ "network-online.target" ] ++ optional cfg.tailscale "tailscaled.service";
          serviceConfig.Type = "oneshot";
          script = ''
            export PATH="$PATH":${pkgs.openssl}/bin
            ${pkgs.curl}/bin/curl --silent -u "$(cat /etc/pushbulletKey)": -X POST https://api.pushbullet.com/v2/pushes --header 'Content-Type: application/json' --data-binary '{"type": "note", "title": "Remote Unlock", "body": "${config.networking.fqdn} requests a password"}' >/dev/null || true
          '';
        };
      };
    };
  };
}
