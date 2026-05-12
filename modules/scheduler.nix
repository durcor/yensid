{
  config,
  pkgs,
  lib,
  ...
}:
let
  cfg = config.yensid.scheduler;
  schedulerRealise = pkgs.callPackage ../packages/yensid-scheduler-realise.nix { };

  builder = lib.types.submodule {
    options = {
      hostName = lib.mkOption {
        type = lib.types.str;
        description = "Hostname of the backend builder.";
      };

      systems = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        description = "System types the backend builder can execute derivations on.";
      };

      sshUser = lib.mkOption {
        type = lib.types.str;
        default = "builder-ssh";
        description = "SSH user to use when connecting to the backend builder.";
      };

      sshKey = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        default = null;
        description = "Path to the private SSH key the scheduler uses for this backend builder.";
      };

      maxJobs = lib.mkOption {
        type = lib.types.int;
        default = 1;
        description = "Number of concurrent jobs this backend builder supports.";
      };

      speedFactor = lib.mkOption {
        type = lib.types.int;
        default = 1;
        description = "Relative speed of this backend builder.";
      };

      supportedFeatures = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [ ];
        description = "Features supported by this backend builder.";
      };

      mandatoryFeatures = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [ ];
        description = "Features mandatory for this backend builder.";
      };
    };
  };
in
{
  options.yensid.scheduler = {
    enable = lib.mkEnableOption "derivation-aware Nix build scheduling";

    clientAuthorizedKeyFiles = lib.mkOption {
      type = lib.types.listOf lib.types.path;
      default = [ ];
      description = "A list of authorized public SSH key files that should be allowed to copy store paths to this scheduler and submit derivations for realization.";
    };

    copyUser = lib.mkOption {
      type = lib.types.str;
      default = "builder-ssh";
      description = "SSH user used by clients for Nix store copies to and from this scheduler.";
    };

    submitUser = lib.mkOption {
      type = lib.types.str;
      default = "yensid-submit";
      description = "SSH user used by clients to submit already-copied derivations for realization on this scheduler.";
    };

    builders = lib.mkOption {
      type = lib.types.attrsOf builder;
      default = { };
      description = "Backend builders that the scheduler's Nix daemon may delegate builds to.";
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = !(config.yensid.proxy.enable or false);
        message = "yensid.proxy.enable and yensid.scheduler.enable cannot both own SSH port 22 on the same host.";
      }
      {
        assertion = cfg.copyUser != cfg.submitUser;
        message = "yensid.scheduler.copyUser and yensid.scheduler.submitUser must be different users.";
      }
    ];

    networking.firewall.allowedTCPPorts = [ 22 ];

    users.users = {
      ${cfg.copyUser} = {
        description = "Yensid scheduler Nix store copy user";
        isSystemUser = true;
        shell = pkgs.bashInteractive;
        group = "users";
        openssh.authorizedKeys.keyFiles = cfg.clientAuthorizedKeyFiles;
      };

      ${cfg.submitUser} = {
        description = "Yensid scheduler derivation submit user";
        isSystemUser = true;
        shell = pkgs.bashInteractive;
        group = "users";
        openssh.authorizedKeys.keyFiles = cfg.clientAuthorizedKeyFiles;
      };
    };

    nix = {
      distributedBuilds = true;
      settings = {
        builders = lib.mkDefault "@/etc/nix/machines";
        max-jobs = lib.mkDefault 0;
        trusted-users = [
          "root"
          cfg.copyUser
          cfg.submitUser
        ];
      };
      buildMachines = lib.mapAttrsToList (
        _:
        builderCfg:
        {
          protocol = "ssh-ng";
          inherit (builderCfg)
            hostName
            systems
            sshUser
            sshKey
            maxJobs
            speedFactor
            supportedFeatures
            mandatoryFeatures
            ;
        }
      ) cfg.builders;
    };

    services.openssh = {
      enable = true;
      extraConfig = ''
        Match User ${cfg.copyUser}
          AllowAgentForwarding no
          AllowTcpForwarding no
          PermitTTY no
          PermitTunnel no
          X11Forwarding no
          ForceCommand /run/wrappers/bin/sudo -n ${config.nix.package.out}/bin/nix-daemon --stdio
        Match User ${cfg.submitUser}
          AllowAgentForwarding no
          AllowTcpForwarding no
          PermitTTY no
          PermitTunnel no
          X11Forwarding no
          ForceCommand ${lib.getExe schedulerRealise}
        Match All
      '';
    };

    security.sudo.extraRules = [
      {
        users = [ cfg.copyUser ];
        commands = [
          {
            command = "${config.nix.package.out}/bin/nix-daemon";
            options = [ "NOPASSWD" ];
          }
        ];
      }
    ];
  };
}
