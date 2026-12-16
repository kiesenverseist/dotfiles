{inputs, pkgs, ...}: {
  imports = [
    ./hypridle.nix
    ./hyprlock.nix
    # ./which-key.nix
    # ./dux.nix
    inputs.self.homeModules.dux
  ];

  wayland.windowManager.hyprland = {
    configType = "lua";
    settings = {
      # source = [
      #   "~/.config/hypr/main.conf"
      #   # "~/.config/hypr/monitors.conf"
      #   # "~/.config/hypr/dms/layout.conf"
      #   "~/.config/hypr/dms/outputs.conf"
      #   "~/.config/hypr/dms/windowrules.conf"
      # ];
      #
      # # bind = [
      # #   "SUPER, grave, overview:toggle,"
      # # ];
      #
      # # smart gaps from wiki
      # workspace = [
      #   "w[tv1]s[false], gapsout:0, gapsin:0"
      #   "f[1]s[false], gapsout:0, gapsin:0"
      # ];
      # windowrule = [
      #   "border_size 0, rounding 0, match:float 0, match:workspace w[tv1]s[false]"
      #   "border_size 0, rounding 0, match:float 0, match:workspace f[1]s[false]"
      # ];
      #
      # # exec-once = [
      # #   "${pkgs.kdePackages.kwallet-pam}/libexec/pam_kwallet_init"
      # # ];
      #
      # xwayland = {
      #   force_zero_scaling = true;
      # };
    };

    extraConfig = ''
      require("main")
    '';

    plugins = [
      # pkgs.hyprlandPlugins.hyprspace
      # pkgs.hyprlandPlugins.hyprbars
    ];
  };
}
