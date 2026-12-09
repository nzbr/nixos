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
    boot.initrd = {
      secrets = {
        "/etc/pushbulletKey" = config.nzbr.assets.pushbulletKey;
      } // optionalAttrs cfg.tailscale {
        "/var/lib/tailscale/tailscaled.state" = "/var/lib/tailscale/tailscaled.state";
      };
      kernelModules = mkIf cfg.tailscale [ "tun" "nf_tables" "nft_compat" ];
      extraFiles = {
        "/etc/ssl/certs/ca-certificates.crt".source = pkgs.runCommand "ca-bundle.crt" { } "cp ${pkgs.cacert}/etc/ssl/certs/ca-bundle.crt $out";
      };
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
        postCommands =
          let
            ipconfig = with builtins; with lib;
              concatStringsSep "\n" (
                flatten (
                  mapAttrsToList
                    (
                      name: value:
                        flatten
                          (
                            map
                              (ip: "ip addr add ${ip.address}/${toString ip.prefixLength} dev ${name}")
                              value.ipv4.addresses
                          )
                        ++ [ "ip link set ${name} up" ]
                    )
                    (config.networking.interfaces)
                )
              );
            luks =
              if cfg.luks then
                "echo 'cryptsetup-askpass' >> /root/.profile"
              else
                "";
            zfs = lib.concatStringsSep "\n"
              (
                builtins.map
                  (vol: "echo 'zfs load-key ${vol} && killall zfs' >> /root/.profile")
                  cfg.zfs
              );
          in
          ''
            # Print console log when logging in via SSH
            echo "dmesg" >> /root/.profile

            # Ask for luks password when logging in via SSH
            ${luks}
            ${zfs}

            # Set hostname
            hostname ${config.networking.hostName}

            # Setup network
            ${ipconfig}

            ${optionalString (cfg.tailscale) ''
              export PATH="$PATH":${pkgs.iptables}/bin
              # Start tailscaled
              ${config.services.tailscale.package}/bin/tailscaled --state=/var/lib/tailscale/tailscaled.state --socket=/run/tailscale/tailscaled.sock --port=${toString config.services.tailscale.port} &
              sleep 3s
            ''}

            echo ""
            echo '######################'
            echo '# NETWORK INTERFACES #'
            echo '######################'
            echo ""
            ip a
            echo ""

            {
              export PATH="$PATH":${pkgs.openssl}/bin
              ${pkgs.curl}/bin/curl --silent -u "$(cat /etc/pushbulletKey)": -X POST https://api.pushbullet.com/v2/pushes --header 'Content-Type: application/json' --data-binary '{"type": "note", "title": "Remote Unlock", "body": "${config.networking.fqdn} requests a password"}' >/dev/null
            } || true
          '';
      };
      postMountCommands = ''
        pkill -x tailscaled || true
      '';
    };
  };
}
