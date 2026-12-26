{
  config,
  pkgs,
  lib,
  inputs,
  ...
}: {
  imports = [
    ./hass.nix
    ./game-servers.nix
    ./vfio.nix
    ./pg.nix
    ./hardware-configuration.nix
    ./media.nix
    ./monitoring.nix
    ./homepage.nix
    ../../hosts/modules
  ];

  # vfio.enable = lib.mkDefault false;
  vfio.enable = false;
  # specialisation."VFIO".configuration = {
  #   system.nixos.tags = ["with-vfio"];
  #   vfio.enable = lib.mkForce true;
  # };

  boot.loader = {
    systemd-boot.enable = false;

    grub = {
      enable = true;
      efiSupport = true;
      device = "nodev";
      configurationLimit = 10;
    };

    efi = {
      canTouchEfiVariables = true;
      efiSysMountPoint = "/boot";
    };
  };

  networking.hostName = "halite"; # Define your hostname.

  # services.displayManager = {
  #   sddm = {
  #     enable = true;
  #     wayland.enable = true;
  #     theme = "sddm-astronaut-theme";
  #     extraPackages = [ pkgs.sddm-astronaut ];
  #   };
  #   defaultSession = "plasma";
  # };
  #
  # services.desktopManager.plasma6.enable = true;

  services.displayManager.dux-greeter = {
    enable = true;
    compositor.name = "hyprland";
  };

  programs.dux-shell.enable = true;
  programs.dux-files.enable = true;
  programs.dux-search.enable = true;
  programs.dux-calendar.enable = true;

  # Enable CUPS to print documents.
  services.printing.enable = true;

  # Enable sound.
  # sound.enable = true;
  security.rtkit.enable = true;
  services.pipewire = {
    alsa.enable = true;
    alsa.support32Bit = true;
  };

  # Enable touchpad support (enabled default in most desktopManager).
  # services.xserver.libinput.enable = true;

  programs.hyprland.enable = true;
  programs.niri.enable = true;
  programs.mango.enable = true;

  programs.steam.enable = true;

  environment.sessionVariables = {
    WLR_NO_HARDWARE_CURSORS = "1";
    NIXOS_OZONE_WL = "1";
  };

  hardware = {
    graphics = {
      extraPackages = [
        pkgs.libvdpau-va-gl
        pkgs.libva-vdpau-driver
        pkgs.libva-utils
      ];
    };

    bluetooth.enable = true;

    nvidia = {
      open = true;
      modesetting.enable = true;
    };
  };

  users.users.zaky = {
    isNormalUser = true;
    extraGroups = [ "video" "render" ];
    shell = pkgs.fish;
  };

  # List packages installed in system profile. To search, run:
  # $ nix search wget
  environment.systemPackages = with pkgs; [
    firefox

    nixd

    # virt-manager
    kdePackages.polkit-kde-agent-1
    virtiofsd

    kitty
  ];

  clan.core.vars.generators.searx = {
    files.key.secret = true;
    script = ''
      ${pkgs.openssl}/bin/openssl rand -base64 32 > $out/key
    '';
  };

  services.searx = {
    enable = true;
    redisCreateLocally = true;
    settings.server = {
      port = 8888;
      bind_address = "0.0.0.0";
      secret_key = config.clan.core.vars.generators.searx.files.key.path;
    };
  };

  xdg.portal.enable = true;
  xdg.portal.extraPortals = [pkgs.xdg-desktop-portal-gtk];

  # List services that you want to enable:

  # Open ports in the firewall.
  # networking.firewall.allowedTCPPorts = [ ... ];
  # networking.firewall.allowedUDPPorts = [ ... ];
  # Or disable the firewall altogether.
  networking.firewall.enable = false;

  # virtualisation
  virtualisation.libvirtd = {
    enable = true;
    qemu = {
      # runAsRoot = false;
    };
    onBoot = "ignore";
    onShutdown = "shutdown";
  };

  virtualisation.spiceUSBRedirection.enable = true;

  # virtualisation.docker.enable = true;

  programs.virt-manager.enable = true;

  networking.interfaces."enp34s0".useDHCP = false;
  networking.bridges."br0".interfaces = ["enp34s0"];
  networking.interfaces."br0".useDHCP = true;
  networking.useNetworkd = true;
  systemd.network.enable = true;
  networking.networkmanager.enable = lib.mkForce false;  # Easiest to use and most distros use this by default.

  # networking.bridges."br0".interfaces = [];
  # networking.interfaces."br0".ipv4.addresses = [
  #   {address="192.168.122.1"; prefixLength=24;}
  # ];
  #
  # services.kea.dhcp4 = {
  #   enable = true;
  #   settings = {
  #     interfaces-config.interfaces = ["br0"];
  #     lease-database = {
  #       name = "/var/lib/kea/dhcp4.leases";
  #       persist = true;
  #       type = "memfile";
  #     };
  #     subnet4 = [
  #       {
  #         id = 1;
  #         subnet = "192.168.122.0/24";
  #         pools = [
  #           {pool = "192.168.122.100 - 192.168.122.200";}
  #
  #       }
  #     ];
  #     valid-lifetime = 4000;
  #   };
  # };

  programs.nbd.enable = true;

  services.tailscale = {
    permitCertUid = "caddy";
  };

  clan.core.vars.generators.tsidp = {
    prompts.ts_auth_key.description = "The key to authenticate with tailscale. For use tailscale's idp.";

    files.env.secret = true;

    script = ''
      cat << EOF > $out/env
        TS_AUTH_KEY=$(cat $prompts/ts_auth_key)
      EOF
    '';
  };

  services.tsidp = {
    enable = true;
    # settings.useLocalTailscaled = true;
    # environmentFile = config.clan.core.vars.generators.tsidp.files.env.path;
  };

  clan.core.vars.generators.lldap.prompts.pass = {
    description = "The admin password for lldap";
    persist = true;
  };

  # services.lldap = {
  #   enable = false;
  #   settings = {
  #     ldap_base_dn = "dc=kiesen,dc=moe";
  #     ldap_user_pass_file = config.clan.core.vars.generators.lldap.files.pass.path;
  #   };
  # };

  clan.core.vars.generators.caddy = {
    prompts = {
      porkbun_key = {
        description = "The key to manage porkbun dns records. For use with DNS challenges with caddy.";
      };
      porkbun_secret = {
        description = "The secret to manage porkbun dns records.";
      };
    };

    files.env.secret = true;

    script = ''
      cat << EOF > $out/env
        PORKBUN_API_KEY=$(cat $prompts/porkbun_key)
        PORKBUN_API_SECRET_KEY=$(cat $prompts/porkbun_secret)
      EOF
    '';
  };

  services.caddy = {
    enable = true;
    package = let
      pkgs-stable = inputs.nixpkgs-stable.legacyPackages.${pkgs.stdenv.system};
    in pkgs-stable.caddy.withPlugins {
      plugins = ["github.com/caddy-dns/porkbun@v0.3.1"];
      hash = "sha256-3XnnBdOW8A+LmmcqR94v1ZkyMoMB3EfBWFv0uBzz4cA=";
    };
    environmentFile = config.clan.core.vars.generators.caddy.files.env.path;
    extraConfig = ''
      (porkbun) {
        tls {
          dns porkbun {
            api_key {env.PORKBUN_API_KEY}
            api_secret_key {env.PORKBUN_API_SECRET_KEY}
          }
          resolvers 1.1.1.1 # https://caddy.community/t/notimp-reponse-to-route53-acme-challenge/25589
        }
      }
    '';
    virtualHosts = let
      inherit (config.services) seerr sonarr radarr deluge komga immich bookorbit searx;
    in {
      "*.kiesen.moe".extraConfig = ''
        import porkbun
      '';

      "jellyfin.kiesen.moe".extraConfig = ''
        reverse_proxy http://127.0.0.1:8096
      ''; # there is no port config for jellyfin
      "seerr.kiesen.moe".extraConfig = ''
        reverse_proxy http://127.0.0.1:${toString seerr.port}
      '';
      "sonarr.kiesen.moe".extraConfig = ''
        reverse_proxy http://127.0.0.1:${toString sonarr.settings.server.port}
      '';
      "radarr.kiesen.moe".extraConfig = ''
        reverse_proxy http://127.0.0.1:${toString radarr.settings.server.port}
      '';
      "deluge.kiesen.moe".extraConfig = ''
        reverse_proxy http://127.0.0.1:${toString deluge.web.port}
      '';
      "komga.kiesen.moe".extraConfig = ''
        reverse_proxy http://127.0.0.1:${toString komga.settings.server.port}
      '';
      # "git.kiesen.moe".extraConfig = ''
      #   reverse_proxy http://127.0.0.1:3000
      #   import porkbun
      # ''; # for when we have a git forge
      "immich.kiesen.moe".extraConfig = ''
        reverse_proxy http://[::1]:${toString immich.port}
      '';
      "bookorbit.kiesen.moe".extraConfig = ''
        reverse_proxy http://127.0.0.1:${toString bookorbit.environment.PORT}
      '';
      "searx.kiesen.moe".extraConfig = ''
        reverse_proxy http://127.0.0.1:${toString searx.settings.server.port}
      '';
      "backstitch.kiesen.moe".extraConfig = ''
        reverse_proxy http://127.0.0.1:3001
      '';
    };
  };

  services.udev = {
    enable = true;
    extraRules = ''
      SUBSYSTEM=="usb", ATTRS{idVendor}=="0694", ATTRS{idProduct}=="0002", MODE="0660", GROUP="users", TAG+="uaccess"
      SUBSYSTEM=="usb", ATTRS{idVendor}=="03eb", ATTRS{idProduct}=="6124", MODE="0660", GROUP="users", TAG+="uaccess"
    '';
  };


  # This value determines the NixOS release from which the default
  # settings for stateful data, like file locations and database versions
  # on your system were taken. It's perfectly fine and recommended to leave
  # this value at the release version of the first install of this system.
  # Before changing this value read the documentation for this option
  # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
  system.stateVersion = "23.11"; # Did you read the comment?
}
