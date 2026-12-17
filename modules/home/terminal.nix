{
  flake = {
    homeModules.terminal =
      {
        pkgs,
        self,
        inputs,
        ...
      }:
      {
        imports = [
          self.homeModules.yazi
          inputs.rex.homeModules.default
        ];
        home.sessionVariables = {
          EDITOR = "nvim";
          VISUAL = "nvim";
        };
        home.packages =
          with pkgs;
          [
            btop
            github-cli
            fastfetch
            ffmpeg
            wget
            dix
            tack
            nix-output-monitor
            tldr
            unrar
            xclip
            xsel
          ]
          ++ (pkgs.lib.optionals pkgs.stdenv.hostPlatform.isLinux [
            parted
            lm_sensors
            pciutils
            exfatprogs
            impala
            nvtop
            wl-clipboard
          ])
          ++ (pkgs.lib.optionals pkgs.stdenv.hostPlatform.isDarwin [
            macmon
          ]);

        # On macOS the Rex app runs the server, so only the CLI is enabled there.
        services.rex.enable = pkgs.stdenv.hostPlatform.isLinux;

        programs = {
          rex = {
            enable = true;
            # Rex defaults otherwise (alt+cmd+arrows focus); plain cmd+v / cmd+- are paste / font size.
            config = ''
              rex.bind("alt+cmd+v", "pane.split", { direction = "right" })
              rex.bind("alt+cmd+-", "pane.split", { direction = "down" })
            '';
          };
          bluetuith.enable = if pkgs.stdenv.hostPlatform.isLinux then true else false;

          oh-my-posh = {
            enable = true;
            useTheme = "emodipt-extend";
            enableBashIntegration = false;
            enableZshIntegration = true;
          };

          zsh = {
            enable = true;
            enableCompletion = true;
            autosuggestion.enable = true;
            syntaxHighlighting.enable = true;

            oh-my-zsh = {
              enable = true;
              theme = ""; # Disable oh-my-zsh theme so oh-my-posh can handle the prompt
              plugins = [
                "git" # Git aliases (gst, gco, gp, etc.)
                "python"
                "sudo" # Press ESC twice to add sudo
                "history" # History search shortcuts
              ];
            };

            initContent = ''
              # Enable fzf keybindings
              [ -f ${pkgs.fzf}/share/fzf/key-bindings.zsh ] && source ${pkgs.fzf}/share/fzf/key-bindings.zsh
              [ -f ${pkgs.fzf}/share/fzf/completion.zsh ] && source ${pkgs.fzf}/share/fzf/completion.zsh

              # Git commit and push function
              gitacp() {
                git add --all
                git commit -m "$1"
                git push
              }

              gitac() {
                git add --all
                git commit -m "$1"
              }

              gita() {
                git add --all
              }

              nixdev() {
                nix develop ~/Documents/Repos/my_nix_flakes/$1
              }

              # Auto-add all SSH keys
              if [ -z "$SSH_AUTH_SOCK" ]; then
                eval $(ssh-agent -s) > /dev/null 2>&1
              fi

              for key in ~/.ssh/id_*; do
                if [[ -f "$key" && ! "$key" =~ \.pub$ ]]; then
                  ssh-add "$key" 2>/dev/null
                fi
              done

              e() {
                local target="''${1:-.}"
                ${if pkgs.stdenv.hostPlatform.isDarwin then "open" else "xdg-open"} "$target"
              }
            '';

            shellAliases = {
              nrs = "_old=$(readlink -f /run/current-system) && nixos-rebuild switch --sudo --flake ~/.dotfiles#$(hostname) && dix diff $_old /run/current-system";
              drs = "ulimit -n 10240 && _old=$(readlink -f /run/current-system) && darwin-rebuild switch --sudo --flake ~/.dotfiles#$(hostname) && dix diff $_old /run/current-system";
              ngc = "sudo nix-env -p /nix/var/nix/profiles/system --delete-generations +2 && sudo nix-collect-garbage --delete-older-than 7d";
              # gh's token avoids GitHub's 60 req/h anonymous API limit (~30 pins).
              nixupp = "(ulimit -n 10240; cd $HOME/.dotfiles && GH_TOKEN=$(gh auth token) tack update)";
              # `e` opens Finder (darwin) or xdg-open/Dolphin (linux) — defined as a shell function in zsh.initContent above
              freecad-x11 = "QT_QPA_PLATFORM=xcb freecad";
              rc2nix = "nix run github:nix-community/plasma-manager > ~/.dotfiles/modules/home/plasma.txt";
              # npx-only: Nix's node has a read-only global prefix, so no `npm i -g`.
              graft = "DO_NOT_TRACK=1 npx -y @nanonets/graft";
            };
          };

          bat = {
            enable = true;
            themes = {
              dracula = {
                src = pkgs.fetchFromGitHub {
                  owner = "dracula";
                  repo = "sublime"; # Bat uses sublime syntax for its themes
                  rev = "26c57ec282abcaa76e57e055f38432bd827ac34e";
                  sha256 = "019hfl4zbn4vm4154hh3bwk6hm7bdxbr1hdww83nabxwjn99ndhv";
                };
                file = "Dracula.tmTheme";
              };
            };
          };

          zoxide = {
            enable = true;
            enableBashIntegration = false;
            enableZshIntegration = true;
          };

          fzf = {
            enable = true;
            enableBashIntegration = false;
            enableZshIntegration = true;
          };

          eza = {
            enable = true;
            enableZshIntegration = true;
          };

          ghostty = {
            enable = true;
            package = if pkgs.stdenv.hostPlatform.isDarwin then pkgs.ghostty-bin else pkgs.ghostty;
            enableZshIntegration = true;
            settings = {
              # Window
              background-opacity = 1.0;
              window-padding-x = 10;
              window-padding-y = 10;
              # title = "Ghostty";

              # Font
              font-family = if pkgs.stdenv.hostPlatform.isDarwin then "Menlo" else "MesloLGM Nerd Font Mono";
              font-size = if pkgs.stdenv.hostPlatform.isDarwin then 13 else 11;
              freetype-load-flags = "hinting,no-force-autohint,no-monochrome,autohint,no-light";
              # Cursor
              cursor-style = "bar";
              cursor-style-blink = true;

              # Colors (Kanagawa Wave)
              background = "1f1f28";
              foreground = "dcd7ba";

              palette = [
                # Normal
                "0=54546d" # black
                "1=c34043" # red
                "2=76946a" # green
                "3=c0a36e" # yellow
                "4=7e9cd8" # blue
                "5=957fb8" # magenta
                "6=6a9589" # cyan
                "7=c8c093" # white
                # Bright
                "8=727169" # bright black
                "9=e82424" # bright red
                "10=98bb6c" # bright green
                "11=e6c384" # bright yellow
                "12=7fb4ca" # bright blue
                "13=938aa9" # bright magenta
                "14=7aa89f" # bright cyan
                "15=dcd7ba" # bright white
              ];

              cursor-color = "c8c093";
              cursor-text = "1f1f28";
              adjust-cursor-thickness = 1;
              selection-background = "2d4f67";
              selection-foreground = "dcd7ba";

              keybind = [
                "ctrl+g=text:lazygit\\n"
                "ctrl+n=text:nvim\\n"
                "ctrl+enter=unbind"
                "ctrl+shift+j=unbind" # free for herdr focus_pane_down
              ];

            };
          };
        };
      };
  };
}
