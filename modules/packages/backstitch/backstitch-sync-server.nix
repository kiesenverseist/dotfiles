{inputs, ...}: {
  flake-file.inputs = {
    crane.url = "github:ipetkov/crane";
  };

  perSystem = {pkgs, ...}: {
    packages.backstitch-sync-server = let
      version = "2.0.1";
      craneLib = inputs.crane.mkLib pkgs;
      repo = pkgs.fetchFromGitHub {
        owner = "inkandswitch";
        repo = "backstitch-sync-server";
        rev = "v${version}";
        hash = "sha256-U3SF0Snubs5cxRL4imzfmVRff+MmtLtZ9EpB/vnvezc=";
      };
      src = craneLib.cleanCargoSource repo;
    in craneLib.buildPackage {
      inherit src;
      strictDeps = true;
      meta.mainProgram = "backstitch-sync-server";
    };
    packages.backstitch-webviewer = let
      version = "1.0.1";
    in pkgs.fetchzip {
      url = "https://github.com/inkandswitch/backstitch-webviewer/releases/download/v${version}/backstitch-webviewer.zip";
      stripRoot=false;
      hash = "sha256-wp3t8eiFO3DqTqNn8LdSzmfToHOE6is5UZvVCxPwW2E=";
    };
  };

  flake.nixosModules.backstitch-sync-server = {config, lib, pkgs, ...}: let
    cfg = config.services.backstitch-sync-server;
  in {
    options.services.backstitch-sync-server = {
      enable = lib.mkEnableOption "backstitch-sync-server";
      package = lib.mkOption {
        type = lib.types.package;
        default = inputs.self.packages.${pkgs.stdenv.hostPlatform.system}.backstitch-sync-server;
      };
      dataDir = lib.mkOption {
        type = lib.types.str;
        default = "/var/lib/backstitch";
      };
      port = lib.mkOption {
        type = lib.types.int;
        default = 3000;
      };
      webviewer = lib.mkOption {
        type = lib.types.str;
        default = "/";
      };
      webviewerPackage = lib.mkOption {
        type = lib.types.package;
        default = inputs.self.packages.${pkgs.stdenv.hostPlatform.system}.backstitch-webviewer;
      };
      auth = lib.mkOption {
        type = lib.types.str;
        default = "none";
      };
      oidcIssuer = lib.mkOption {
        type = lib.types.str;
        default = "";
      };
      oidcClientID = lib.mkOption {
        type = lib.types.str;
        default = "";
      };
      oidcRedirectPort = lib.mkOption {
        type = lib.types.int;
        default = 58656;
      };
    };

    config = lib.mkIf cfg.enable {
      systemd.services.backstitch-sync-server = {
        description = "Backstitch-sync-server - The backend for live Godot sync";

        wantedBy = ["multi-user.target"];
        after = ["network.target"];

        serviceConfig = {
          Type = "simple";
          ExecStart = ''
            ${lib.getExe cfg.package}\
              --data-dir ${cfg.dataDir}\
              --port ${toString cfg.port}\
              --webviewer "${cfg.webviewer}"\
              --webviewer-path "${cfg.webviewerPackage}"\
              --auth "${cfg.auth}"\
              --oidc-issuer "${cfg.oidcIssuer}"\
              --oidc-client-id "${cfg.oidcClientID}"\
              --oidc-redirect-port "${toString cfg.oidcRedirectPort}"
          '';

          StateDirectory = "backstitch";
          WorkingDirectory = cfg.dataDir;
          StateDirectoryMode = "0700";
          RuntimeDirectory = "backstitch";
          RuntimeDirectoryMode = "0700";

          DynamicUser = true;
          ProtectHome = true;
          Restart = "on-failure";
        };
      };
    };
  };
}
