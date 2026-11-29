{
  flake.vars = {

    obsidian = {
      # Vault path relative to $HOME. Consumed by obs.nix (vault target) and
      # sym.nix (source of the ~/.claude symlinks, under <vault>/_drasleona).
      vault = "Documents/ObsNotes";
    };

    zotero = {
      # Zotero data dir relative to $HOME. Inside the Nextcloud sync root, so the
      # generated markdown and figures follow the library to other machines.
      dir = "Nextcloud/AppData/Zotero";
    };

    nextcloud = {
      hostName = "nextcloud.arondil.local";
      IP = "0.0.0.0";
      port = 10081;

    };

    miniflux = {
      hostName = "miniflux.arondil.local";
      IP = "0.0.0.0";
      port = 8090;
    };

    kiwix = {
      hostName = "kiwix.arondil.local";
    };

    openWebUI = {
      hostName = "ai.arondil.local";
      IP = "0.0.0.0";
      port = 11111;
    };

    ollama = {
      IP = "127.0.0.1";
      port = 11434;
    };

    audiobookshelf = {
      hostName = "audiobookshelf.arondil.local";
      IP = "0.0.0.0";
      port = 13378;
    };

    paperless = {
      hostName = "paperless.arondil.local";
      IP = "0.0.0.0";
      port = 3169;
    };
  };
}
