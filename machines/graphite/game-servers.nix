{
  config,
  # lib,
  pkgs,
  # modulesPath,
  inputs,
  ...
}: let
  # factorio-custom = pkgs.callPackage ./factorio-custom {releaseType = "headless";};
in {
  imports = [
    ../../hosts/modules/satisfactory.nix
    inputs.nix-minecraft.nixosModules.minecraft-servers
    # inputs.foundryvtt.nixosModules.foundryvtt
  ];
  nixpkgs.overlays = [inputs.nix-minecraft.overlay];

  clan.core.vars.generators.factorio = {
    prompts.password = {
      description = "the password for the factorio game";
    };

    files.settings.secret = true;
    script = ''
      cat << EOF > $out/settings
        {
          "game-password": "$(cat $prompts/password)"
        }
      EOF
    '';
  };

  services.factorio = {
    enable = true;
    lan = true;
    # bind = "[::]";
    requireUserVerification = false;
    nonBlockingSaving = true;
    # saveName = "spaceage-m";
    # saveName = "default";
    saveName = "vanilla";
    extraSettingsFile = config.clan.core.vars.generators.factorio.files.settings.path;
    admins = ["kiesenverseist"];
    # package = factorio-custom;
  };

  # services.foundryvtt = {
  #   enable = false;
  #   # hostName = "graphite";
  #   minifyStaticFiles = true;
  #   package = inputs.foundryvtt.packages.${pkgs.system}.foundryvtt_12; # Sets the version to the latest FoundryVTT v12.
  #   proxyPort = 443;
  #   proxySSL = true;
  #   upnp = false;
  # };

  services.satisfactory = {
    enable = false;
  };

  services.minecraft-servers = {
    enable = true;
    eula = true;
    servers = {
      maryam = {
        enable = true;
        autoStart = false;
      };
      crobblemon = {
        enable = true;
        package = pkgs.writeShellApplication {
          name = "crobblemon-runner";
          text = ''java "$@" -jar server.jar nogui'';
          runtimeInputs = [pkgs.jdk21];
        };
        autoStart = false;
        jvmOpts = "-Xms6G -Xmx12G -XX:+UseZGC -XX:+ZGenerational";
      };
      gtnh = {
        enable = true;
        package = pkgs.writeShellApplication {
          name = "gtnh-runner";
          text = ''java "$@" -jar lwjgl3ify-forgePatches.jar nogui'';
          runtimeInputs = [pkgs.jdk25];
        };
        autoStart = false;
        jvmOpts = "-Xms6G -Xmx6G -Dfml.readTimeout=180 @java9args.txt";
      };
      kiesens_pack = let 
        inherit (inputs.nix-minecraft.lib) collectFilesAt;
        modpack = pkgs.fetchModrinthModpack {
          url = "https://cdn.modrinth.com/data/aiyZy0Bi/versions/YNAF43Oc/Kiesen%27s%20pack%200.6.1.mrpack";
          packHash = "sha256-W/gkHpTh2eyZZMyaQy/mfTsCaURW1cs9wcTiNyLA024=";
          side = "server";
        };

        mods = collectFilesAt modpack "mods";
        serverMods = removeAttrs mods [
          "mods/connector-2.0.0-beta.14+1.21.1-full.jar" 
          "mods/continuity-3.0.0+1.21.neoforge.jar"
          "mods/controlify-3.0.0-beta.3+1.21.1-neoforge.jar"
          "mods/BetterGrassify-1.7.0+neoforge.1.21.1.jar"
          "mods/distraction_free_recipes-neoforge-1.2.1-1.21.1.jar"
          "mods/ConnectorExtras-1.12.1+1.21.1.jar"
        ];
        symlinks = serverMods // {
          # "mods/directauth.jar" = pkgs.fetchurl {
          #   pname = "directauth";
          #   version = "1.0.0";
          #   url = "https://www.curseforge.com/minecraft/mc-mods/directauth/download/7313986";
          #   hash = "";
          # };
          "mods/directauth.jar" = let 
            version = "1.0.0";
          in pkgs.requireFile {
            name = "directauth-${version}.jar";
            message = ''
              Please download directauth from:
              https://www.curseforge.com/minecraft/mc-mods/directauth/download/7313986

              Then add it to the nix store with:
              nix-store --add-fixed sha256 directauth-${version}.jar
            '';
            hash = "sha256-uyMWctk/1mh3NNRJuxE5mVucysvCmGkg+RfDG+xBVcs=";
          };
        };
      in {
        enable = true;
        package = pkgs.minecraftServers.neoforge-1_21_1-21_1_227;
        autoStart = false;
        jvmOpts = "-Xms6G -Xmx12G -XX:+UseZGC -XX:+ZGenerational";
        serverProperties = {
          online-mode = false;
          allow-flight = true;
        };
        inherit symlinks;
      };
      vcc = {
        enable = true;
        autoStart = false;
        serverProperties = {
          online-mode = false;
        };
      };
    };
  };
}
