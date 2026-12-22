{
  inputs,
  self,
  ...
}:
{
  # Define the darwinConfiguration for this host
  flake.darwinConfigurations.leona = inputs.nix-darwin.lib.darwinSystem {
    specialArgs = {
      inherit inputs self;
      vars = self.vars;
    };
    modules = [
      self.darwinModules.hostLeona
      # self.darwinModules.gc
      self.darwinModules.kanata
      self.darwinModules.homebrew
      # self.darwinModules.skhd
      self.darwinModules.aerospace
      # self.darwinModules.sketchy
      # self.darwinModules.hermes
      self.darwinModules.tailscale
    ];
  };

  # Define the actual configuration module
  flake.darwinModules.hostLeona =
    { pkgs, ... }:
    {
      imports = [
        inputs.home-manager.darwinModules.home-manager
        inputs.sops-nix.darwinModules.sops

      ];
      services.mykanata.enable = true;

      security.pam.services.sudo_local = {
        touchIdAuth = true;
        reattach = true;
      };
      home-manager = {
        useGlobalPkgs = true;
        useUserPackages = true;
        extraSpecialArgs = {
          inherit inputs self;
          vars = self.vars;
          hostname = "leona";
        };
        users = {
          alik = import ./_files/home.nix;
        };
        backupFileExtension = "backup";
      };

      # Define the user so home-manager can get homeDirectory
      users.users.alik = {
        name = "alik";
        home = "/Users/alik";
        openssh.authorizedKeys.keys = [
          "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIHM4OxN12MXUT1BdZ6hR1ZEN+XH5zAFX8kQLrrlQP4MS arondil"
        ];
      };
      # networking.computerName = "leona";
      networking.hostName = "leona";
      networking.wakeOnLan.enable = true;
      # Other resolvers hand back Cloudflare's 188.114.96.0/22 edge.
      networking.knownNetworkServices = [ "Wi-Fi" ];
      networking.dns = [
        "1.1.1.1"
        "1.0.0.1"
      ];

      # System packages
      nixpkgs.hostPlatform = "aarch64-darwin";
      nixpkgs.config.allowUnfree = true;
      environment.systemPackages = with pkgs; [
        git
        vscode
        uv
        raycast
        nixd # nix language server
        nil
        nixfmt # nix formatter
        nixfmt-tree # treefmt
        age
        sops
        wireguard-tools
        klayout
        fastfetch
        discord
        protonmail-desktop
        proton-authenticator
        duti # set default apps for file types
        util-linux
        inputs.claude-code-nix.packages.${pkgs.stdenv.hostPlatform.system}.default
      ];

      # Nix settings
      # System configuration
      nix.settings.experimental-features = "nix-command flakes";
      nix.enable = false;

      # Launch agents for apps to start at login
      launchd.user.agents.vanilla = {
        serviceConfig = {
          ProgramArguments = [ "/Applications/Vanilla.app/Contents/MacOS/Vanilla" ];
          RunAtLoad = true;
        };
      };

      # macOS System
      system.primaryUser = "alik";
      system.stateVersion = 6;
      system.keyboard.enableKeyMapping = true;
      system.defaults = {
        controlcenter = {
          BatteryShowPercentage = true;
          Bluetooth = true;
        };
        WindowManager.EnableStandardClickToShowDesktop = false;
        NSGlobalDomain.NSAutomaticWindowAnimationsEnabled = false;
        NSGlobalDomain._HIHideMenuBar = false;
        NSGlobalDomain.NSWindowShouldDragOnGesture = true;

        dock = {
          mouse-over-hilite-stack = true;
          autohide = true;
          mru-spaces = false;
        };

        finder = {
          AppleShowAllExtensions = true;
          AppleShowAllFiles = true;
          ShowPathbar = true;
          FXPreferredViewStyle = "Nlsv";
          FXRemoveOldTrashItems = true;
        };
        loginwindow.LoginwindowText = "AliKaanSun";
        screencapture.location = "/Users/alik/Nextcloud/ScreenShots";
        CustomUserPreferences = {
          # Rex app settings; init.lua's rex.set only covers resume rules so far.
          "com.superlogical.rex" = {
            "Workspace.terminalFontName" = "FiraCode Nerd Font Mono";
            "Workspace.terminalFontPointSize" = 14;
            "Workspace.cursorShadersEnabled" = true;
            "Workspace.cursorShader" = "blaze";
            "Workspace.terminalCopyOnSelect" = true;
            # Vertical tabs live in the sidebar.
            "Workspace.tabStyle" = "vertical";
            "Workspace.sidebarPosition" = "left";
            "Workspace.sidebarCollapsed" = false;
          };
          "com.apple.symbolichotkeys" = {
            AppleSymbolicHotKeys = {
              # "60" = {
              #   # Disable '^ + Space' for selecting the previous input source
              #   enabled = false;
              # };
              # "61" = {
              #   # Disable '^ + Option + Space' for selecting the next input source
              #   enabled = false;
              # };
              # Disable 'Cmd + Space' for Spotlight Search
              "64" = {
                enabled = false;
              };
              # Disable 'Cmd + Alt + Space' for Finder search window
              "65" = {
                # Set to false to disable
                enabled = true;
              };
            };
          };
        };
      };

      documentation.doc.enable = false;
      system.tools.darwin-uninstaller.enable = false;

    }; # Flake output
} # File output
