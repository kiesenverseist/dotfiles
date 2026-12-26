{pkgs, ...}: {

  boot.tmp.cleanOnBoot = true;
  zramSwap.enable = true;
  time.timeZone = "Australia/Sydney";

  users.users.root.openssh.authorizedKeys.keys = [''ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAILB44rGxgd27wPLkuUrHXlnrpEhqVQX92k1F3TVNYIWQ kiesen@graphite''];

  users.users.kiesen = {
    isNormalUser = true;
    shell = pkgs.fish;
    extraGroups = ["wheel"];

    openssh.authorizedKeys.keys = [''ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAILB44rGxgd27wPLkuUrHXlnrpEhqVQX92k1F3TVNYIWQ kiesen@graphite''];
  };

  nixpkgs.config.allowUnfree = true;
  nixpkgs.hostPlatform = "x86_64-linux";
  nix.settings = {
    experimental-features = ["nix-command" "flakes"];
    trusted-users = ["root" "@wheel"];
  };

  environment.systemPackages = [
    pkgs.wget
    pkgs.curl
    pkgs.btop
  ];

  # Programs
  programs.fish.enable = true;
  programs.git.enable = true;
  programs.tmux.enable = true;
  programs.neovim.defaultEditor = true;
  programs.htop.enable = true;
  programs.nh = {
    enable = true;
    clean.enable = true;
  };

  # Serivces
  services.openssh.enable = true;

  services.tailscale = {
    enable = true;
    # permitCertUid = "caddy";
  };

  services.caddy = {
    enable = true;

    virtualHosts."152.69.171.68".extraConfig = ''
      respond "Hello, world! from ip"
    '';

    virtualHosts."hello.kiesen.moe".extraConfig = ''
      respond "Hello, moe world!"
    '';

    virtualHosts."hello.kiesen.dev".extraConfig = ''
      respond "Hello, dev world!"
    '';

    virtualHosts."knot.kiesen.dev".extraConfig = ''
      reverse_proxy 127.0.0.1:5555
    '';

    virtualHosts."spindle.kiesen.dev".extraConfig = ''
      reverse_proxy halite.ladon-minnow.ts.net:5556
    '';

    # virtualHosts."sf.kiesen.moe".extraConfig = ''
    #   reverse_proxy graphite.ladon-minnow.ts.net
    # '';

  };

  security.acme = {
    acceptTerms = true;
    defaults.email = "creativeibi77@gmail.com";
  };

  networking = let
    # real ips are used as nat doesn't understand domains
    graphite = "100.119.227.45";
    # halite = "100.120.252.116";
  in {
    # domain = "subnet09102314.vcn09102314.oraclevcn.com";

    nat = {
      enable = true;
      externalInterface = "tailscale0";
      internalInterfaces = ["ens3"];
      forwardPorts = let
        entry = ip: src: dest: [
          {
            destination = "${ip}:${toString dest}";
            proto = "tcp";
            sourcePort = src;
          }
          {
            destination = "${ip}:${toString dest}";
            proto = "udp";
            sourcePort = src;
          }
        ];
        dentry = ip: port: entry ip port port;
      in
        []
        ++ (dentry graphite 7777) # satisfactory
        # ++ (dentry halite 25565) # minecraft vault hunters
        ++ (dentry graphite 25565) # minecraft custom modded
        ++ (dentry graphite 34197); # factorio
    };

    nftables = {
      enable = true;
      ruleset = let
        entry = ip: port: ''
          iifname "ens3" tcp dport ${toString port} dnat to ${ip}:${toString port}
          iifname "ens3" udp dport ${toString port} dnat to ${ip}:${toString port}
        '';
      in ''
        table ip nat {
          chain PREROUTING {
            type nat hook prerouting priority dstnat; policy accept;
            ${entry graphite 7777}
            ${entry graphite 25565}
            ${entry graphite 34197}
          }
        }
      '';
    };

    firewall = let
      common = [
        7777 # satisfactory
        25565 # minecraft
      ];
    in {
      allowedTCPPorts =
        [
          80
          443 # http and https
        ]
        ++ common;
      allowedUDPPorts = [34197] ++ common;
    };
  };

  system.stateVersion = "23.11";
}
