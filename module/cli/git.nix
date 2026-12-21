{ config, lib, ... }:
with lib;
{

  options.nzbr.cli.git = with types; {
    enable = mkEnableOption "Enables customized git settings";
    userInfo = mkEnableOption "Set more specific values like name and email";
  };

  config = mkIf config.nzbr.cli.git.enable (
    {
      nzbr.home.config = {
        programs.git = recursiveUpdate
          {
            enable = true;
            lfs.enable = true;
            settings = {
              core.autocrlf = "input";
              init.defaultBranch = "main";
              pull.rebase = false;
            };
          }
          (
            if config.nzbr.cli.git.userInfo
            then {
              settings.user = {
                name = "nzbr";
                email = "mail" + "@" + "nzbr.de";
              };
            }
            else { }
          );
        programs.delta = {
          enable = true;
          enableGitIntegration = true;
        };
      };
    }
  );

}
