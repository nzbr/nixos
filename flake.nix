{
  description = "my very own special snowflake";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";
    nixpkgs-2611.url = "github:NixOS/nixpkgs/nixos-26.11";
    nixpkgs-2505.url = "github:NixOS/nixpkgs/nixos-25.05";
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixos-unstable";
    nixpkgs-master.url = "github:NixOS/nixpkgs/master";
    nixos-hardware.url = "github:NixOS/nixos-hardware/master";
    nixos-generators = {
      url = "github:nix-community/nixos-generators";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    flake-utils.url = "github:numtide/flake-utils";
    home-manager = {
      url = "github:nix-community/home-manager/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nixos-wsl = {
      url = "github:nix-community/NixOS-WSL/release-26.05";
      # url = "/home/nzbr/Projekte/NixOS-WSL";
      inputs.flake-compat.follows = "flake-compat";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    base = {
      url = "github:nix-basement/nix-basement/24.05";
      # url = "/home/nzbr/devsaur/nixos-base";
      # url = "/storage/nzbr/devsaur/nixos-base";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.flake-utils.follows = "flake-utils";
    };
    naersk = {
      # rust package builder
      url = "github:nix-community/naersk";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    agenix = {
      url = "github:ryantm/agenix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    rust-overlay = {
      url = "github:oxalica/rust-overlay";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nirgenx = {
      url = "github:nzbr/nirgenx";
      inputs.flake-compat.follows = "flake-compat";
      inputs.flake-utils.follows = "flake-utils";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    dotfiles = {
      url = "github:nzbr/dotfiles";
      # TODO: submodules = true; (once that is supported)
      flake = false;
    };
    flake-compat = {
      url = "github:edolstra/flake-compat";
      flake = false;
    };
    razer-nari = {
      flake = false;
      url = "github:imustafin/razer-nari-pulseaudio-profile";
    };
    wsld = {
      flake = false;
      url = "github:nbdd0121/wsld";
    };
    cert-manager-desec = {
      flake = false;
      url = "github:kmorning/cert-manager-webhook-desec";
    };
    # ceph-csi = {
    #   flake = false;
    #   url = "github:ceph/ceph-csi/release-v3.4";
    # };
    syncthing-key-generator = {
      flake = false;
      url = "github:mtreece/syncthing-key-generator";
    };
    code-on-incus = {
      flake = false;
      url = "github:mensfeld/code-on-incus";
    };
  };

  outputs =
    inputs @ { self
    , flake-utils
    , nixpkgs
    , ...
    }:
    let
      baseLib = import ./lib/base.nix { lib = nixpkgs.lib; };
      lib = with nixpkgs.lib; foldl recursiveUpdate nixpkgs.lib ((map (x: import x { inherit lib; }) (baseLib.findModules ".nix" ./lib)) ++ [ inputs.nirgenx.lib ]);
    in
    with builtins; with lib; {
      inherit lib;

      nixosModules =
        let
          modulesPath = "${self}/module";
        in
        listToAttrs (
          map
            (file:
              nameValuePair'
                (removePrefix "${modulesPath}/" file)
                (import file)
            )
            (lib.findModules ".nix" modulesPath)
        );

      nixosConfigurations =
        let
          allConfigs = system:
            let
              mkDefaultSystem = hostName: mkSystem hostName [ ];
              mkSystem = hostName: extraModules: (nixosSystem {
                inherit system;
                specialArgs = {
                  inherit lib inputs system hostName extraModules;
                };
                modules =
                  [
                    {
                      imports = mapAttrsToList
                        (name: type: "${self}/core/${name}")
                        (readDir "${self}/core");

                      nzbr.flake = {
                        root = "${inputs.self}";
                        assets = "${inputs.self}/asset";
                        host = "${inputs.self}/host/${hostName}";
                      };
                    }
                  ];
              });
            in
            (listToAttrs (map
              (hostName:
                lib.nameValuePair
                  hostName
                  (
                    (
                      mkDefaultSystem hostName
                    )
                    # // (
                    #   mapAttrs'
                    #     (n: v: nameValuePair' (removeSuffix ".nix" n) (mkSystem hostName [ "${self}/host/${hostName}/${n}" ]))
                    #     (
                    #       filterAttrs
                    #         (n: v: (v == "regular") && (hasSuffix ".nix" n) && (n != "default.nix"))
                    #         (readDir "${self}/host/${hostName}")
                    #     )
                    # )
                  )
              )
              (mapAttrsToList (name: type: name) (readDir "${self}/host"))
            ));
        in
        mapAttrs
          (n: v: (allConfigs v.config.nzbr.system).${n})
          (allConfigs "x86_64-linux");
    } //
    (flake-utils.lib.eachSystem
      lib.systems.flakeExposed
      (system:
      let
        pkgs = (import "${inputs.nixpkgs}" { inherit system; });
        naersk = pkgs.callPackage "${inputs.naersk}" { };
        python3 = pkgs.python3.withPackages (pypi: with pypi; [
          pygraphviz
        ]);
        scripts = {
          "depgraph" = pkgs.replaceVarsWith {
            name = "depgraph";
            src = ./script/depgraph;
            dir = "bin";
            isExecutable = true;
            meta.mainProgram = "depgraph";

            replacements = {
              inherit (pkgs) python3 nix;
            };
          };
          "deploy" = pkgs.replaceVarsWith {
            name = "deploy";
            src = ./script/deploy;
            dir = "bin";
            isExecutable = true;
            meta.mainProgram = "deploy";

            replacements = {
              inherit (pkgs) powershell nix openssh;
              nom = pkgs.nix-output-monitor;
            };
          };
          "encrypt" = pkgs.replaceVarsWith {
            name = "encrypt";
            src = ./script/encrypt;
            dir = "bin";
            isExecutable = true;
            meta.mainProgram = "encrypt";

            replacements = {
              inherit (pkgs) bash nix gnused age;
            };
          };
          "rekey" = pkgs.replaceVarsWith {
            name = "rekey";
            src = ./script/rekey;
            dir = "bin";
            isExecutable = true;
            meta.mainProgram = "rekey";

            replacements = {
              inherit (pkgs) bash nix gnused age jq findutils parallel;
            };
          };
          "decrypt" = pkgs.replaceVarsWith {
            name = "decrypt";
            src = ./script/decrypt;
            dir = "bin";
            isExecutable = true;
            meta.mainProgram = "decrypt";

            replacements = {
              inherit (pkgs) bash age;
            };
          };
          "s3-collect-garbage" = pkgs.replaceVarsWith {
            name = "s3-collect-garbage";
            src = ./script/s3-collect-garbage;
            dir = "bin";
            isExecutable = true;
            meta.mainProgram = "s3-collect-garbage";

            replacements = {
              inherit (pkgs) powershell;
            };
          };
          "s3-create-gcroot" = pkgs.replaceVarsWith {
            name = "s3-create-gcroot";
            src = ./script/s3-create-gcroot;
            dir = "bin";
            isExecutable = true;
            meta.mainProgram = "s3-create-gcroot";

            replacements = {
              inherit (pkgs) powershell;
            };
          };
        };
      in
      (with builtins; with nixpkgs; with lib; rec {

        devShell = pkgs.mkShell {
          buildInputs =
            let
              ifAvailable = collection: package: (orElse collection system { ${package} = [ ]; }).${package};
              agenix = ifAvailable inputs.agenix.packages "agenix";
              devAgenix = pkgs.writeShellScriptBin "agenix" ''
                for arg in "$@"; do
                  if [[ "$arg" == "-i" || "$arg" == "--identity" ]]; then
                    exec ${agenix}/bin/agenix "$@"
                  fi
                done
                exec ${agenix}/bin/agenix -i "$HOME/.config/age/identity.age" "$@"
              '';
              packages =
                with pkgs; (flatten [
                  nix
                  (if lib.isDerivation agenix then devAgenix else [ ])
                  graphviz
                  morph
                  nh # nixos-rebuild etc wrapper
                  nixpkgs-fmt
                  rage
                  (ifAvailable inputs.nirgenx.packages "helm-update")
                  (ifAvailable inputs.nirgenx.packages "yaml2nix")
                  python3
                ])
                ++
                mapAttrsToList
                  (name: drv: pkgs.writeShellScriptBin name "set -ex\nexec ${pkgs.nix}/bin/nix run .#${name} \"$@\"")
                  scripts;
            in
            packages;
        };

        checks = {
          nixpkgs-fmt = pkgs.runCommand "check-nixpkgs-fmt" { nativeBuildInputs = [ pkgs.nixpkgs-fmt ]; } ''
            nixpkgs-fmt --check ${./.}
            touch $out
          '';
        };

        apps = mapAttrs'
          (name: value:
            nameValuePair'
              name
              {
                type = "app";
                program = "${lib.getExe value}";
              }
          )
          (scripts // packages);

        packages =
          filterAttrs
            (name: pkg: (elem system (orElse pkg.meta "platforms" [ system ])))
            (
              loadPackages pkgs { inherit inputs naersk; } ".pkg.nix" ./package # import all packages from pkg directory
            );

      }))
    );
}
