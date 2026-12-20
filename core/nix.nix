{ inputs, config, pkgs, lib, system, ... }:
with builtins; with lib;
{
  nixpkgs.config = {
    allowUnfree = true;
    nvidia.acceptLicense = true;

    packageOverrides = {
      local = inputs.self.packages.${system}; # import local packages
    } //
    # import packages from inputs
    lib.mapAttrs
      (name: value: import value {
        inherit system;
        config = config.nixpkgs.config;
      })
      (with inputs; {
        unstable = nixpkgs-unstable;
        master = nixpkgs-master;
        "2611" = nixpkgs-2611;
        "2505" = nixpkgs-2505;
      });
  };

  nix = {
    extraOptions = ''
      experimental-features = nix-command flakes
      ${optionalString config.nzbr.agenix.enable "netrc-file = ${config.nzbr.assets."cache-netrc"}"}
    '';

    settings = {
      substituters = [
        "https://u523435-sub5.your-storagebox.de"
      ];
      trusted-public-keys = [
        "u523435-sub5.your-storagebox.de:L8hgIH3sheEjFLfrY2xHwm7Lm2bnMcETsF4pI3tvlok="
      ];
      auto-optimise-store = true;
    };

    registry.nixpkgs = {
      from = {
        id = "nixpkgs";
        type = "indirect";
      };
      exact = true;
      flake = inputs.nixpkgs;
    };

    gc = {
      automatic = mkDefault false;
      dates = "weekly";
      options = "--delete-older-than 30d";
    };
  };

  system.build.package = hostPkgs; # For building with nix build

  # Let 'nixos-version --json' know about the Git revision
  # of this flake.
  system.configurationRevision = lib.mkIf (inputs.self ? rev) inputs.self.rev;
}
