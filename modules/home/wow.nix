{
  flake.homeModules.wow =
    { inputs, pkgs, ... }:
    let
      # home-manager runs on the global pkgs, so a nixpkgs.overlays entry here would be ignored.
      wow-addons = (inputs.nix-warcraft.overlays.default pkgs pkgs).wow-addons;
    in
    {
      imports = [ inputs.nix-warcraft.homeManagerModules.default ];

      programs.wow = {
        enable = true;
        # Battle.net's clicks land in the wrong place under Wine's native Wayland driver.
        wayland = false;
        protonPackage = inputs.proton-ge-nix.packages.${pkgs.stdenv.hostPlatform.system}.proton-ge.steamcompattool;
        prefixDir = "/mnt/storage/games/battlenet-wow";
        versions.forever = {
          addonDir = "/mnt/storage/games/battlenet/World of Warcraft/_forever_/Interface/AddOns";
          mutableAddOns = true;
          addonPackages = with wow-addons; [
            bigwigs.core
            gatherlite
            whats-training
            baganator
            handynotes
            auctionator
            forever-dungeon-journal
            rarescanner-forever
            rxp-guides
            syndicator
            spoken
            better-fishing
            compass-forever
          ];
        };
      };
    };
}
