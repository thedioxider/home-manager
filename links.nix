{
  config,
  globLink,
  homeDirectory,
  ...
}:
let
  link = config.lib.file.mkOutOfStoreSymlink;
  mkGlobLink = localPath: {
    source = globLink config localPath;
    recursive = true;
  };
in
{
  xdg.configFile = {
    kitty = mkGlobLink "config/kitty";
    halloy = mkGlobLink "config/halloy";
    "home-manager".source = link "${homeDirectory}/.hm";
  };

  home.file = {
    ".nixos".source = link "/etc/nixos";
  };
}
