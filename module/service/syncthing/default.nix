{ config, lib, pkgs, modulesPath, inputs, ... }:
with builtins; with lib; {
  options.nzbr.service.syncthing = with types; {
    enable = mkEnableOption "syncthing";
    scanInterval = mkIntOpt 3600;
  };

  config =
    let
      cfg = config.nzbr.service.syncthing;
    in
    mkIf cfg.enable (
      let
        host = config.networking.hostName;
        cert = config.nzbr.assets."syncthing/cert.pem";
        key = config.nzbr.assets."syncthing/key.pem";
      in
      (
        {
          services.syncthing = {
            enable = true;
            package = pkgs."2611".syncthing;
            systemService = true;
            user = config.nzbr.user;
            group = "users";
            openDefaultPorts = true;
            dataDir = lib.mkDefault "/home/nzbr";
          } // (
            let
              baseDir = (lib.removeSuffix "/" config.services.syncthing.dataDir) + "/";
            in
            {
              cert = "${cert}";
              key = "${key}";
              overrideDevices = true;
              overrideFolders = true;
              settings = {
                devices =
                  let
                    hostsDir = "${inputs.self}/host";
                  in
                  (recursiveUpdate
                    (
                      foldl recursiveUpdate { }
                        (
                          mapAttrsToList
                            (n: v:
                              let
                                cert = "${hostsDir}/${n}/syncthing/cert.pem";
                                encoder = pkgs.stdenv.mkDerivation {
                                  name = "encoder";
                                  buildInputs = [
                                    (pkgs.python3.withPackages
                                      (pypi: [
                                        pypi.python-stdnum
                                      ])
                                    )
                                  ];
                                  buildCommand = ''
                                    cp ${inputs.syncthing-key-generator}/tools/encoded-id.py $out
                                    patchShebangs --host $out
                                  '';
                                };
                                id = (readFile (pkgs.runCommand "id" { nativeBuildInputs = [ pkgs.openssl ]; } ''
                                  openssl x509 -in ${cert} -outform der | openssl dgst -binary -sha256 | base32 | ${encoder} | tr -d '\n' > $out
                                ''));
                              in
                              if pathExists cert
                              then {
                                ${n} = {
                                  inherit id;
                                };
                              }
                              else { }
                            )
                            (readDir hostsDir)
                        )
                    )
                    {
                      earthquake = {
                        addresses = [ "quic://10.0.1.2:22000" "quic://earthquake.nzbr.de" "quic://100.71.200.40:22000" "dynamic" ];
                        introducer = true;
                      };

                      # borealis.id = "PCEFGSJ-LCJ7MN5-AINGYGA-DK6B7XP-4OMKTI5-PKWUGPE-3M6BXOV-7FJPJAO";
                      # hurricane-win.id = "ORTVEOF-CUZIQQI-HXPIVQW-FSS4B3F-JVSDTQV-GBB233Q-ESXFKKW-GWNPNQN";
                      # macos-vm.id = "24K2KDG-I5SD2KE-L3BR5C2-3EM4MTF-ITUVGLX-5OJCBXJ-AQDHMEZ-MX47KQW";
                      # magnetar.id = "P2OE7AV-FBSSBQ6-36CIVTO-COUVSML-NPOBSBL-IBFNQYF-3MGIFEI-3MXOYQB";
                      # nebula.id = "3LXFJEH-7XU7B7X-C3UQNMD-OZ2UVYJ-2EGXDEW-SH22AMB-K6DHR53-X4SU7QO";
                      # uli.id = "ZOTIOGW-NRF4IWB-BXJGBLB-QGZLA6A-NEOX3CV-5DK5O2V-6PFKBXH-VK4F3AK";
                      pulsar-win.id = "G4LJTCP-K5TZNMH-RQJHHKU-LSGRKT4-JCECCK5-PX3KCYG-TZE3B6R-TN42UQQ";
                      zenith.id = "IL5JUX2-QY5GPB5-UF3X2T3-ZT45I4U-UZLAUD6-2SS3BP6-OOV5JMG-LUFO2QY";
                    }
                  );
                folders =
                  lib.mapAttrs' (n: v: lib.nameValuePair n (v // { path = (baseDir + n); rescanIntervalS = cfg.scanInterval; })) (# Set the path
                    # Only add folders that should be synced with the current host
                    lib.filterAttrs (n: v: lib.any (it: it == host) v.devices) (import ./folders.conf));
              };
            }
          );
        }
      )
    );
}
