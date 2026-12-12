{ pkgs, inputs, ... }:
let
  luaPlugins = pkgs.linkFarm "lua-plugins" [
    {
      name = "smw";
      path = inputs.hyprland-split-monitor-workspaces;
    }
  ];
  graceful-hyprshutdown = pkgs.writeShellApplication {
    name = "graceful-hyprshutdown";
    runtimeInputs = with pkgs; [ hyprshutdown ];
    text = ''
      if [ -z "''${GRACEFUL_HS_DETACHED:-}" ]; then
        GRACEFUL_HS_DETACHED=1 exec setsid -f "$0" "$@" </dev/null >/dev/null 2>&1
      fi

      post_cmd=""
      args=()
      while [ $# -gt 0 ]; do
        case "$1" in
          -p | --post-cmd)
            post_cmd="$2"
            shift 2
            ;;
          *)
            args+=("$1")
            shift
            ;;
        esac
      done

      marker=$(mktemp -t hyprshutdown-XXXXXX.done)
      rm -f "$marker"
      hyprshutdown --no-fork --post-cmd "touch $marker; $post_cmd" "''${args[@]}"
      sleep 0.5
      [ -e "$marker" ] && exit 0
      systemctl --user start quickshell.service awww.service
    '';
  };
in
{
  imports = [
    ./links.nix
    ./runner.nix
  ];

  wayland.windowManager.hyprland = {
    enable = true;
    package = inputs.hyprland.packages.${pkgs.stdenv.buildPlatform.system}.default;
    xwayland.enable = true;
    systemd.enableXdgAutostart = true;

    configType = "lua";
    extraConfig = ''
      -- load lua plugins from nix store
      package.path = "${luaPlugins}/?.lua;"
        .. "${luaPlugins}/?/init.lua;"
        .. package.path

      dofile("/home/dio/.config/hypr/hyprmoncfg-monitors.lua")

      local root = debug.getinfo(1, "S").source:match("@(.*/)")
      package.path = root .. "land/?.lua;" .. package.path
      require("core")
    '';
  };

  home.packages = [
    graceful-hyprshutdown
  ]
  ++ (with pkgs; [
    hyprmoncfg
    grim
    slurp
    gpu-screen-recorder
    hyprland-guiutils
    hyprland-protocols
    kdePackages.spectacle

    waypaper

    # file managers
    yazi
    nemo-with-extensions

    lm_sensors
  ]);

  services.hyprpolkitagent.enable = true;
  services.hypridle.enable = true;
  programs.hyprlock.enable = true;
  programs.quickshell = {
    enable = true;
    systemd = {
      enable = true;
      target = "hyprland-session.target";
    };
  };
  services.hyprtacle = {
    enable = true;
    manualCursorHide = {
      enable = true;
      # delay = 350;
    };
  };
  # programs.satty = {
  #   enable = true;
  #   settings = {
  #     general = {
  #       fullscreen = "current-screen";
  #       early-exit = [ "copy" ];
  #       output-filename = "~/Pictures/Screenshots/screenshot-%Y-%m-%d_%H%M%S.png";
  #       actions-on-right-click = [ "exit" ];
  #       actions-on-enter = [ "save-to-clipboard" ];
  #       actions-on-escape = [ "exit" ];
  #     };
  #     font = {
  #       family = "CaskaydiaCove NFM";
  #       fallback = [ "Roboto" ];
  #     };
  #   };
  # };
  programs.waybar = {
    enable = false;
    # systemd = {
    #   enable = true;
    #   targets = [ "hyprland-session.target" ];
    # };
  };
  services.awww.enable = true;
}
