{ config, lib, pkgs, modulesPath, ... }:
with builtins; with lib;
{
  options.nzbr.pattern.common.enable = mkEnableOption "Common default settings suited for any kind of system";

  config =
    let
      cfg = config.nzbr.pattern.common;
    in
    mkIf cfg.enable {

      nzbr = {
        agenix.enable = lib.mkDefault true;
        channels.enable = true;

        cli = {
          dotfiles.enable = true;
          direnv.enable = true;
          sudo.enable = true;
        };

        service = {
          ssh = {
            enable = true;
            authorizedSystems = [ ];
            authorizedKeys = [
              "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAAEAQDIDuVY18Jft4KSR5Ve3ZJjHeKffY1r8m/hCwyxUfb4TP3CRcqW1pzua4FrYclIQKBRa1e6kQGIgz15C0CFJmmm5a84423dIaGdDU4uxP7kyonJx5bmHelSdvi9SZv0VhRhy8wvPYKAd2g5zX0rUHg6UytSApBCe8oCDLjjm+bOm3qZ10NawxoYLLUnpQdDy7BLJQLHMWot+MaIddZcDxXdz9JSv5VI8+kmAQbBq/tH8F9K/ZcMhPwAQYm+iTKanJLfrHLkAb13NZvtxh7BoPo+wNzYF89JKMwojUYYDVelvVa6X+peKpn/CGHrZjFGVLrX8E5Tt3qzOszPk0/XorYwJbOiIcNXp28SBNpR9z/+VogpuJP34KAIxUQzhIUhf62fyArfN8MLwnEJxuW3TWIimxJCboBKo+ZE95hevmvGy92fFG1X1glrJ5qUWKGa17kSZnjdbdGVG2BXL6rrckna6ClSEontF9I7qu/tX6Yhb4G3LEo8n5YSCxwoAvJICio6Szwtrz/QjkQ//jWr67pObvp6QlbTmenXN7TRVPj6OZOUhD7faEXT+ceCc/C9CdzkRt5wWL7zU55edrG0SELc5OExy5h/seKiq4yJA/V3C6eIgvbgyA2om8vZm2QsAMdV+imhdC6NJqMr/vIGI8YZ0VOVorsMgvOD6Ag7N7c5H0IlNtee3ipCguMtRS2ZMnry+C6lmOZEzN72AXP7yEQm8sDMa/rJkFrArD3+sE0skhjmnHezdJaEFaybagwW/8PnrsdAtrKeUldHQ/5jyLCrZervsvLqEkw8SNzWuXNTjLXvVwlmwqfyTWVM8JObuhWOKLWoBAQBDxZK68vEEAXsEuDlri01Q6DOITj4wIhFLwwj1S8wbh0wWE8t+ovw9T+ie1WmkW0NI/PpZudXaAeFt2G27zBFgpzZZy/kGaHMUcFXw7126wdap+NGXPkAvPCAhE2MQIl6FHJK3Caa8XPPFksq3lIAWSzksHcsQYq+dy1AsCVfD0xWxSnNXmxKCcB56XmqvYDNHzhyXhXLVVzML8eWL0Dvo70gyyoSlCuCBwkn+S+JKENN5Uw8drJjpTlSYLysts74UEjBMpe+LtyxNz2jBs9OPSWdFsXof3K0NTBg63whe1LUfgI85bJrMUv6sW8At+QDnga5M4wT3OYmk4esOLh68Ip5WeQLZOTGKysyKjhl7/73JhY8zGHBq3v4PGYUDN/eJSH7v0NGQDm4BQb/YEituyTw2BV7K3To5F2HYE7RH1dgi88FWCyRFtyAUeNXsIIzbcBWz/cAMryieXtPit/NgGCJTFr7+RlMortrMG3b5FkLCK9ObAxiKT/MsFyIZ++vInYhpeNdWlHT nzbr@pulsar"
            ];
          };
        };

        home.config = {
          home.file.cache-marker = {
            target = ".cache/CACHEDIR.TAG";
            text = ''
              Signature: 8a477f597d28d172789f06886806bc55
            '';
          };
        };
      };

      environment.systemPackages = with pkgs; [
        bat
        btop
        diskus
        eza
        eternal-terminal
        fastfetch
        file
        git
        gnupg
        htop
        inetutils
        killall
        pv
        rsync
        stow
        tmux
        vim
        wget
        starship

        cabextract
        p7zip
        unzip
        zip

        ntfs3g

        local."import"
        local.comma
      ];

      programs = {
        zsh.enable = true;
        ssh.startAgent = !config.services.gnome.gcr-ssh-agent.enable;
        ssh.extraConfig = mkBefore ''
          HostKeyAlgorithms -*ssh-ed25519*,*nistp256*
          PubkeyAcceptedAlgorithms -*ssh-ed25519*,*nistp256*
          RequiredRSASize 3072
        '';
        mosh.enable = true;
      };

      i18n = {
        defaultLocale = "de_DE.UTF-8";
        supportedLocales = lib.mkDefault [
          "de_DE.UTF-8/UTF-8"
          "en_US.UTF-8/UTF-8"
        ];
      };
      console.keyMap = "us";

      time.timeZone = "Europe/Berlin";

      networking.firewall = {
        enable = true;
        allowPing = true;
        allowedTCPPorts = [ ];
        allowedUDPPorts = [ ];
      };

      users = {
        defaultUserShell = pkgs.zsh;
        mutableUsers = false;
        users.root = {
          hashedPasswordFile = config.nzbr.assets."root.password";
        };
        users.${config.nzbr.user} = {
          uid = 1000;
          isNormalUser = true;
          hashedPasswordFile = config.nzbr.assets."nzbr.password";
          extraGroups = [ "wheel" "plugdev" ];
        };
      };

      boot.kernel.sysctl = {
        "kernel.sysrq" = 1;
        "vm.swappiness" = 1;
      };

      hardware.enableRedistributableFirmware = true;
      powerManagement.cpuFreqGovernor = lib.mkDefault "ondemand";
    };
}
