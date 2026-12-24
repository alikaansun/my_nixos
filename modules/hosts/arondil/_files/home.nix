{
  config,
  pkgs,
  inputs,
  hostname,
  self,
  ...
}:
let
  pythonEnv = import ../../../_files/pythonEnv.nix { inherit pkgs; };
in
{

  imports = [
    self.homeModules.common
    self.homeModules.plasma
    self.homeModules.terminal
    self.homeModules.sym
    self.homeModules.obs
    self.homeModules.nvim
    self.homeModules.git
    self.homeModules.herdr
    self.homeModules.ssh
    self.homeModules.wow
  ];

  home.username = "alik";
  home.homeDirectory = "/home/alik";
  home.stateVersion = "24.11"; # Please read the comment before changing.

  home.packages = with pkgs; [
    pythonEnv
    uv
    nodejs
    blender # 3D modeling and animation
    gimp # Image editing
    typst
    texliveFull
    zotero
    onlyoffice-desktopeditors
    tor-browser
    ardour # Audio recording and editing
    lingot # tuner
    element-desktop # matrix chat
    freecad
    handy # offline speech-to-text
    # musescore      # Music notation software
  ];

  # Let Home Manager install and manage itself.
  programs.home-manager.enable = true;

}
