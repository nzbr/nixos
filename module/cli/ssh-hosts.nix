{ config, pkgs, lib, ... }:
with builtins; with lib;
let
  root = config.nzbr.flake.root;
in
{
  services.openssh.knownHosts = mkIf (root != null) (
    lib.listToAttrs
      (concatMap
        (hostname:
          map
            (key: lib.nameValuePair
              "${hostname}/${key}"
              {
                hostNames = [
                  hostname
                  "${hostname}.nzbr.de"
                  "${hostname}.nzbr.net"
                  "${hostname}.dragon-augmented.ts.net"
                ];
                publicKeyFile = "${root}/host/${hostname}/${key}";
              })
            (attrNames (filterAttrs
              (name: type: type == "regular" && match "ssh_host_.*_key[.]pub" name != null)
              (readDir "${root}/host/${hostname}")))
        )
        (
          lib.mapAttrsToList
            (name: _: name)
            (filterAttrs
              (name: type: type == "directory")
              (readDir "${root}/host"))
        )
      )
  );
}
