{ lib, hostName, ... }:
with builtins; with lib; {
  networking.hostName = hostName;
  networking.domain = lib.mkDefault "nzbr.net";
}
