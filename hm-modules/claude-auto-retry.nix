{
  config,
  lib,
  pkgs,
  ...
}: let
  jsonFormat = pkgs.formats.json {};
  cfg = config.programs.claude-auto-retry;
in {
  imports = [];
  options = {
    programs.claude-auto-retry = {
      enable = lib.mkEnableOption "claude-auto-retry";
      package = lib.mkOption {
        type = lib.types.package;
        default = pkgs.callPackage ../pkgs/claude-auto-retry {};
      };
      enableBashIntegration = lib.mkEnableOption "Bash integration";
      enableZshIntegration = lib.mkEnableOption "Zsh integration";
      settings = lib.mkOption {
        type = jsonFormat.type;
        default = {};
        example = lib.literalExpression ''
          {
            maxRetries = 5;
            marginSeconds = 60;
          }
        '';
        description = "Configuration written to ~/.claude-auto-retry.json.";
      };
      defaultTimezone = lib.mkOption {
        type = lib.types.str;
        default = "Asia/Singapore";
        example = "Asia/Tokyo";
        description = "Default IANA timezone for rate limit reset times that lack an explicit timezone (e.g. GLM Coding Plan).";
      };
    };
  };
  config = lib.mkIf cfg.enable {
    home = {
      packages = [cfg.package];

      file.".claude-auto-retry.json" = {
        source = jsonFormat.generate "claude-auto-retry.json" (cfg.settings
          // {
            defaultTimezone = cfg.defaultTimezone;
          });
      };
    };

    programs = {
      bash.initExtra = lib.mkIf cfg.enableBashIntegration ''
        eval "$(${cfg.package}/bin/claude-auto-retry print-wrapper bash)"
      '';

      zsh.initContent = lib.mkIf cfg.enableZshIntegration ''
        eval "$(${cfg.package}/bin/claude-auto-retry print-wrapper zsh)"
      '';
    };
  };
}
