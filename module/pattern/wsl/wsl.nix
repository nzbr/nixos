{ config, lib, inputs, pkgs, modulesPath, ... }:
with builtins; with lib; {
  options = with types; {
    nzbr.pattern.wsl = {
      enable = mkEnableOption "Windows Subsystem for Linux guest";
    };

    environment.windowsPackages = mkOption {
      type = listOf package;
      default = [ ];
    };
  };

  config =
    let
      cfg = config.nzbr.pattern.wsl;
    in
    mkIf cfg.enable {
      wsl = {
        enable = true;
        defaultUser = config.nzbr.user;
        startMenuLaunchers = true;
        # docker-native.enable = mkDefault true;
        # docker-native.addToDockerGroup = true;

        # nativeSystemd = true;

        # interop.register = mkDefault false;

        wslConf.automount.root = "/drv";
      };

      nzbr.pattern.common.enable = true;
      nzbr.desktop.gnome.enable = true;

      services.displayManager.gdm.enable = lib.mkForce false;
      services.displayManager.autoLogin.enable = lib.mkForce false;

      networking.networkmanager.enable = lib.mkForce false;

      environment = {
        systemPackages = with pkgs; [
          firefox
          virt-manager
          wsl-open
          xdg-utils
        ];

        variables = {
          # Theme config
          # QT_QPA_PLATFORMTHEME = "gtk2"; # already set somewhere else?
          XDG_CURRENT_DESKTOP = "gnome";

          QT_QPA_PLATFORM = "wayland;xcb";
          SDL_VIDEODRIVER = "wayland";
          NIXOS_OZONE_WL = "1"; # chromium
          OZONE_PLATFORM = "wayland"; # electron
        };
      };

      system.activationScripts = {
        wsl-cleanup.text = ''
          for x in $(${pkgs.findutils}/bin/find / -maxdepth 1 -name 'wsl*'); do
            rmdir $x || true
          done
        '';
      };

      fileSystems = {
        "/tmp" = {
          device = "tmpfs";
          fsType = "tmpfs";
          options = [ "size=4G" ];
        };
        "/proc" = {
          device = "proc";
          fsType = "proc";
        };
      } // lib.listToAttrs (
        map
          (distro: lib.nameValuePair
            ("/drv/" + distro)
            { label = distro; fsType = "ext4"; options = [ "defaults" "noauto" ]; }
          ) [ "Arch" "Ubuntu" ]
      );

      users.users = {
        ${config.nzbr.user} = {
          uid = 1000;
        };
      };

      # # X410 support on :1
      # systemd.services.x410 = {
      #   wantedBy = [ "multi-user.target" ];
      #   script = ''
      #     ${pkgs.socat}/bin/socat -b65536 UNIX-LISTEN:/tmp/.X11-unix/X1,fork,mode=777 VSOCK-CONNECT:2:6000
      #   '';
      # };
      # environment.variables.DISPLAY = ":1";

      systemd.user.services.ssh-agent-bridge = {
        wantedBy = [ "default.target" ];
        serviceConfig.ExecStart = "${getExe pkgs.socat} \"UNIX-LISTEN:%t/ssh-agent-bridge.sock,fork,unlink-early,umask=077\" 'EXEC:/drv/c/Windows/System32/WindowsPowerShell/v1.0/powershell.exe -c \"npiperelay -ei -s $env:SSH_AUTH_SOCK\"'";
      };
      environment.variables.SSH_AUTH_SOCK = "$XDG_RUNTIME_DIR/ssh-agent-bridge.sock";

      environment.windowsPackages = with pkgs; [
        file
        nix
        nixpkgs-fmt
      ];

      services.udev.enable = lib.mkDefault false;
      hardware.firmware = mkOverride 60 [ ];

      system.build.winBin =
        pkgs.runCommand "windows-path" { } (concatStringsSep "\n"
          (
            [ "mkdir -p $out" ]
            ++
            (flatten
              (map
                (drv:
                  map
                    (exe:
                      let
                        bin = pkgs.pkgsCross.mingwW64.callPackage
                          (
                            { stdenv, writeText, replaceVarsWith, ... }: stdenv.mkDerivation {
                              name = "${exe}.exe";

                              src = replaceVarsWith {
                                name = "${exe}.cpp";
                                src = ./winBin.cpp;

                                replacements = {
                                  inherit drv exe;
                                  automountRoot = config.wsl.wslConf.automount.root;
                                };
                              };

                              buildCommand = ''
                                cp $src ${exe}.cpp
                                $CXX -o $out ${exe}.cpp
                              '';
                            }
                          )
                          { };
                      in
                      "cp ${bin} $out/${exe}.exe"
                    )
                    (
                      if (readDir drv) ? "bin"
                      then (attrNames (readDir "${drv}/bin"))
                      else [ ]
                    )
                )
                config.environment.windowsPackages
              )
            )
          )
        );

      system.activationScripts.windows-path = stringAfter [ ] ''
        mkdir -p ${config.wsl.wslConf.automount.root}/.wsl-wrappers;
        ${pkgs.rsync}/bin/rsync -avr --delete ${config.system.build.winBin}/. ${config.wsl.wslConf.automount.root}/c/.wsl-wrappers/;
      '';
    };
}
