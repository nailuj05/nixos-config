{ config, lib, pkgs, ... }:

let
  # niri has no native output mirroring - 26.04 still answers the Mutter
  # DisplayConfig mirror request with "Mirroring is not yet supported" - so
  # "mirror" here means: capture the internal panel with wl-mirror and show it
  # fullscreen on the external output. Bound to Mod+Shift+M in niri-config.kdl;
  # running it again kills the mirror and goes back to extending.
  #
  # `niri msg` is deliberately taken from PATH rather than runtimeInputs, so it
  # is always the same build as the running compositor.
  niri-mirror-toggle = pkgs.writeShellApplication {
    name = "niri-mirror-toggle";
    runtimeInputs = with pkgs; [ wl-mirror jq libnotify procps ];
    text = ''
      internal="eDP-1"

      if pkill -x wl-mirror; then
        notify-send -a niri "Mirroring off"
        exit 0
      fi

      # First enabled output that is not the internal panel. A disabled or
      # unconfigured output reports "logical": null, hence the filter.
      external=$(niri msg --json outputs | jq -r --arg internal "$internal" '
        [ to_entries[]
          | select(.key != $internal and .value.logical != null)
          | .key
        ] | first // empty')

      if [ -z "$external" ]; then
        notify-send -a niri "Mirroring" "No external display connected"
        exit 1
      fi

      notify-send -a niri "Mirroring" "$internal to $external"
      exec wl-mirror --fullscreen-output "$external" --scaling fit "$internal"
    '';
  };
in
{
  home.username = "julian";
  home.homeDirectory = "/home/julian";
  home.stateVersion = "25.11";

  home.packages = with pkgs; [
    libnotify           # notify-send, for exercising the notification server
    papirus-icon-theme  # tray + notification app icons resolve against this
    adwaita-icon-theme  # hicolor fallback
    pavucontrol         # opened from the volume row in quick settings
    swaybg              # wallpaper, autostarted by niri
    udiskie             # automount, autostarted by niri

    wofi                # Mod+R launcher
    grim                # Mod+Shift+S screenshot
    slurp               # region select for the above
    wf-recorder         # Mod+S screen recording
    hyprpicker          # Mod+Shift+C colour picker
    nautilus            # Mod+E file manager
    imv
    niri-mirror-toggle  # Mod+Shift+M mirror to external display

    claude-code
    bluetui
    wl-clipboard
    yt-dlp
    ffmpeg
    imagemagick
    unzip
    gnumake
    tree
    gcc
    ty
    traceroute
    dig
    openssl

    blender
    godot

    qbittorrent
    spotify
    discord
    obsidian
    signal-desktop
    thunderbird
    anki-bin
    pandoc
    gimp
    mpv

    unityhub
    
    libreoffice
    hyphenDicts.en_GB  # British English
    hyphenDicts.de_DE
  ];

  gtk = {
    enable = true;
    iconTheme = {
      name = "Papirus-Dark";
      package = pkgs.papirus-icon-theme;
    };
  };

  xdg.configFile."quickshell".source =
    config.lib.file.mkOutOfStoreSymlink
      "${config.home.homeDirectory}/nixos-config/quickshell";

  xdg.configFile."niri/config.kdl".source =
    config.lib.file.mkOutOfStoreSymlink
      "${config.home.homeDirectory}/nixos-config/home/niri-config.kdl";

  xdg.configFile."wofi/style.css".source = ./wofi-style.css;

  # --- btop ----------------------------------------------------------
  programs.btop = {
    enable = true;
    settings = {
      theme_background = false;
    };
  };

  # --- swaylock ------------------------------------------------------
  programs.swaylock = {
    enable = true;
    package = null;
    settings = {
      image = "${config.home.homeDirectory}/Pictures/nord-bg.png";
      scaling = "fill";
    };
  };
  
  # --- emacs ---------------------------------------------------------
  programs.emacs = {
    enable = true;
    package = pkgs.emacs-pgtk;
  };

  services.emacs = {
    enable = true;
    client.enable = true;
    socketActivation.enable = true;
  };

  home.file.".emacs".source =
    config.lib.file.mkOutOfStoreSymlink
      "${config.home.homeDirectory}/dotfiles/emacs/.emacs";

  home.file.".emacs.d".source =
    config.lib.file.mkOutOfStoreSymlink
      "${config.home.homeDirectory}/dotfiles/emacs/.emacs.d";

  home.file.".emacs.custom.el".source =
    config.lib.file.mkOutOfStoreSymlink
      "${config.home.homeDirectory}/dotfiles/emacs/.emacs.custom.el";

  # --- shell --------------------------------------------------------

  programs.zsh.shellAliases = {
    et = "emacsclient -nw -cq";
    em = "emacsclient -cqn";
    bc = "bc -l";
    # Enter a flake's devShell keeping this shell, so the p10k prompt and aliases survive.
    nd = "nix develop -c $SHELL";
  };

  programs.kitty = {
    enable = true;
    font = {
      name = "JetBrainsMono Nerd Font";
      size = 12;
    };
    settings = {
      # Breathing room inside the window; niri's own `gaps` handles the
      # space *between* windows.
      window_padding_width = 8;

      # Slight transparency. Much below ~0.9 and code starts fighting the
      # wallpaper for attention.
      background_opacity = "0.95";
      background = "#0d0e0d"; # matches the shell's Theme.base

      confirm_os_window_close = 0;
      bold_font = "auto";
      italic_font = "auto";
      bold_italic_font = "auto";
    };
    shellIntegration.enableZshIntegration = true;
  };

  # --- direnv -------------------------------------------
  
  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
    enableZshIntegration = true;
  };
  
  # --- zsh -------------------------------------------------
  programs.zsh = {
    enable = true;
    syntaxHighlighting.enable = true;
    autosuggestion.enable = true;
    enableCompletion = true;

    plugins = [
      {
        name = "powerlevel10k";
        src = pkgs.zsh-powerlevel10k;
        file = "share/zsh-powerlevel10k/powerlevel10k.zsh-theme";
      }
    ];

    initContent = lib.mkMerge [
      (lib.mkBefore ''
        if [[ -r "''${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-''${(%):-%n}.zsh" ]]; then
          source "''${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-''${(%):-%n}.zsh"
        fi
      '')
      ''
        [[ ! -f ~/.p10k.zsh ]] || source ~/.p10k.zsh
        ets() {
          emacsclient -nw -cq "/sudo::$1"
        }
      ''
      ''
        bindkey '^[[H'    beginning-of-line
        bindkey '^[OH'    beginning-of-line
        bindkey '^[[F'    end-of-line
        bindkey '^[OF'    end-of-line

        bindkey '^[[3~'   delete-char

        # Ctrl+Left / Ctrl+Right jump a word at a time.
        bindkey '^[[1;5D' backward-word
        bindkey '^[[1;5C' forward-word

        eval "$(direnv hook zsh)"
      ''

      ''
        if [[ -n "$KITTY_WINDOW_ID" ]]; then
          alias kssh="kitten ssh"
        fi
      ''

      ''
        claude-work() {
          CLAUDE_CONFIG_DIR=~/.claude-work claude "$@"
        }
      ''
    ];
  };

  # --- git -------------------------------------------------
  programs.git = {
    enable = true;
    package = pkgs.gitFull;   # need this for credential-libsecret, send-email, gitk
    lfs.enable = true;
    ignores = [ ".direnv/" "result" "result-*" ".envrc.local" ];
    
    settings = {
      user.name = "Julian Limburg";
      user.email = "julian.limburg@gmx.de";

      delta.enable = true;

      aliases = {
        s = "status -sb";
        lg = "log --oneline --graph --decorate";
        fixup = "commit --fixup";
        ri = "rebase -i --autosquash";
      };
      
      init.defaultBranch = "main";

      push = { autoSetupRemote = true; default = "current"; followTags = true; };
      pull.rebase = true;

      rebase = { autoStash = true; updateRefs = true; };
      fetch = { prune = true; pruneTags = true; };

      diff = { algorithm = "histogram"; colorMoved = "default"; };
      merge.conflictstyle = "zdiff3";
      rerere = { enabled = true; autoupdate = true; };

      branch.sort = "-committerdate";
      tag.sort = "-version:refname";
      column.ui = "auto";

      # object integrity, relevant given your threat model
      transfer.fsckObjects = true;
      fetch.fsckObjects = true;
      receive.fsckObjects = true;

      core = { untrackedCache = true; fsmonitor = true; };
    };
  };

  programs.home-manager.enable = true;
}
