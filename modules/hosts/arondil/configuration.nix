{
  inputs,
  self,
  config,
  ...
}:
{
  # Define the nixosConfiguration for this host
  flake.nixosConfigurations.arondil = inputs.nixpkgs.lib.nixosSystem {
    specialArgs = {
      inherit inputs self;
      vars = self.vars;
    };

    modules = [
      self.nixosModules.hostArondil
    ];
  };

  # Define the actual configuration module
  flake.nixosModules.hostArondil =
    { config, pkgs, ... }:
    {
      imports = [
        ./_files/hardware-configuration.nix

        # Core system modules
        inputs.home-manager.nixosModules.home-manager
        inputs.sops-nix.nixosModules.sops

        #CUSTOM-MODULES
        self.nixosModules.common # Dont disable it
        self.nixosModules.gc # garbage collection and store opt
        self.nixosModules.gaming
        self.nixosModules.virtualisation
        self.nixosModules.tailscale

        #DESKTOP-MODULES
        self.nixosModules.kde

        #SERVER-MODULES
        # self.nixosModules.localai
        # self.nixosModules.caddy
        # self.nixosModules.audiobookshelf
        # self.nixosModules.miniflux
        # self.nixosModules.nextcloud
        # self.nixosModules.rustdeskServer

      ];
      home-manager = {
        useGlobalPkgs = true;
        useUserPackages = true;

        extraSpecialArgs = {
          inherit inputs self;
          hostname = config.networking.hostName;
          vars = self.vars;
        };

        users = {
          alik = import ./_files/home.nix;
        };

        backupFileExtension = "backup";
      };

      #Mount extra drive and make it
      fileSystems."/mnt/D" = {
        device = "/dev/disk/by-uuid/218ce1d4-70e8-4b81-aa2b-3abab153a6b4";
        fsType = "ext4";
        options = [
          "defaults"
          "rw"
        ];
      };
      fileSystems."/mnt/storage" = {
        device = "/dev/disk/by-uuid/d9fa4b2b-2319-4a8f-b84b-859182eaa719";
        fsType = "ext4";
        options = [
          "defaults"
          "rw"
          "user"
          "exec"
        ];
      };
      # 4TB IronWolf HDD, used for Nextcloud backups
      fileSystems."/mnt/backup" = {
        device = "/dev/disk/by-label/backup";
        fsType = "ext4";
        options = [
          "defaults"
          "noatime"
          "nofail"
        ];
      };

      systemd.tmpfiles.rules = [ "d /mnt/backup 0755 alik users -" ];
      #Zotero requires the exact package to be permitted, will be deleted
      nixpkgs.config.permittedInsecurePackages = [
        "firefox-esr-140-bin-unwrapped-140.17.0esr"
      ];
      # Use systemd to set permissions after mount
      systemd.services.setStoragePermissions = {
        description = "Set permissions on /mnt/storage after mount";
        after = [ "mnt-storage.mount" ];
        requires = [ "mnt-storage.mount" ];
        wantedBy = [ "multi-user.target" ];
        serviceConfig = {
          Type = "oneshot";
          RemainAfterExit = true;
        };
        script = ''
          mkdir -p /mnt/storage/AppData
          chown -R alik:users /mnt/storage/AppData
          chmod -R 755 /mnt/storage/AppData

          mkdir -p /mnt/D
          chown alik:users /mnt/D
          chmod -R 777 /mnt/D
        '';
      };

      sops.secrets.arondil_lan_ipv4 = { };
      sops.secrets.lan_gateway = { };
      sops.templates."eno1.env" = {
        content = ''
          ARONDIL_LAN_IPV4=${config.sops.placeholder.arondil_lan_ipv4}
          LAN_GATEWAY=${config.sops.placeholder.lan_gateway}
        '';
        restartUnits = [ "NetworkManager-ensure-profiles.service" ];
      };

      # Bridge network for nas
      networking = {
        hostName = "arondil";
        #   interfaces.eno1 = {
        #   ipv4.addresses = [{
        #     address = "192.168.10.1";
        #     prefixLength = 24;
        #   }];
        # };

        # NM substitutes $VARS from the sops-rendered env file, so the addresses never enter the store.
        networkmanager.ensureProfiles.environmentFiles = [ config.sops.templates."eno1.env".path ];
        networkmanager.ensureProfiles.profiles.eno1 = {
          connection = {
            id = "eno1";
            type = "ethernet";
            interface-name = "eno1";
            autoconnect = true;
          };
          ipv4 = {
            method = "manual";
            address1 = "$ARONDIL_LAN_IPV4/24,$LAN_GATEWAY";
            dns = "$LAN_GATEWAY;";
          };
          ipv6.method = "auto";
        };
      };

      boot.loader = {
        efi = {
          canTouchEfiVariables = true;
          efiSysMountPoint = "/boot/efi";
        };
        grub = {
          efiSupport = true;
          #efiInstallAsRemovable = true;
          device = "nodev";
          fontSize = 30;
          timeoutStyle = "hidden";
        };
      };

      # Enable CUPS to print documents.
      # services.printing.enable = true;

      hardware.graphics = {
        enable = true;
        enable32Bit = true;
      };
      programs.nix-ld.enable = true;
      programs.nix-ld.libraries = [ pkgs.expat ];
      services.xserver.videoDrivers = [ "amdgpu" ];
      # RX 9070 can't wake from BACO once the dock switches away and leaves it headless; display stays dark until reboot
      boot.kernelParams = [ "amdgpu.runpm=0" ];
      # services.xserver.videoDrivers = ["nvidia"];
      # hardware.nvidia = {
      #   modesetting.enable = true;
      #   open = true;
      # };

      # Enable automatic login for the user.services.displayManager.autoLogin
      services.displayManager.autoLogin.enable = true;
      services.displayManager.autoLogin.user = "alik";

      services.trezord.enable = true;
      # Enable the OpenSSH daemon.
      services.openssh.enable = true;
      users.users.alik.openssh.authorizedKeys.keys = [
        "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIKU9/5OgwGbaysmXNNbrXG+PXPmmAEGh1MpclyFv1yDl leona"
      ];

      # Open ports in the firewall.
      # networking.firewall.allowedTCPPorts = [ ... ];
      # networking.firewall.allowedUDPPorts = [ ... ];
      # Or disable the firewall altogether.
      # networking.firewall.enable = false;

      # This value determines the NixOS release from which the default
      # settings for stateful data, like file locations and database versions
      # on your system were taken. It‘s perfectly fine and recommended to leave
      # this value at the release version of the first install of this system.
      # Before changing this value read the documentation for this option
      # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
      system.stateVersion = "24.11"; # Did you read the comment?

    };
}
