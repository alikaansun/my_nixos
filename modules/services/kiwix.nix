{
  flake.nixosModules.kiwix =
    {
      config,
      pkgs,
      vars,
      ...
    }:
    {
      # kiwix-manage, for adding/removing ZIMs in the library below
      environment.systemPackages = [ pkgs.kiwix-tools ];

      services.kiwix-serve = {
        enable = true;
        address = "127.0.0.1";
        libraryPath = "/srv/kiwix/library.xml";
        # Picks up `kiwix-manage add/remove` without a restart or rebuild
        extraArgs = [ "--monitorLibrary" ];
      };

      # kiwix-serve exits if library.xml is missing, so seed an empty one.
      # Owned by alik so kiwix-manage works without sudo; the service's
      # DynamicUser only needs world-read on the dir, the XML and the ZIMs.
      systemd.tmpfiles.rules = [
        "d /srv/kiwix 0755 alik users -"
        ''f /srv/kiwix/library.xml 0644 alik users - <library version="20110515"></library>''
      ];

      services.caddy.virtualHosts."${vars.kiwix.hostName}".extraConfig = ''
        tls internal
        reverse_proxy 127.0.0.1:${toString config.services.kiwix-serve.port}
      '';
    };
}
