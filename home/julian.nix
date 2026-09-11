{ config, lib, pkgs, ... }:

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

    spotify
    obsidian
    thunderbird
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
      # btop paints its own opaque background over the terminal's. Off means
      # "use whatever the terminal has", which is kitty's background_opacity.
      theme_background = false;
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

  # Carried over from dotfiles/zsh/.bash_aliases. -c makes a new frame, -q
  # skips the startup message; -nw keeps it in the terminal and -n returns
  # instead of blocking until the frame closes.
  programs.zsh.shellAliases = {
    et = "emacsclient -nw -cq";
    em = "emacsclient -cqn";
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
      background_opacity = "0.92";
      background = "#0d0e13"; # matches the shell's Theme.base

      confirm_os_window_close = 0;
      bold_font = "auto";
      italic_font = "auto";
      bold_italic_font = "auto";
    };
    shellIntegration.enableZshIntegration = true;
  };

  # zsh itself is enabled system-wide, and the aliases plus the ssh/zoxide
  # functions stay in configuration.nix so they keep working without
  # home-manager. This half is only the prompt.
  programs.zsh = {
    enable = true;

    # Sourced last by home-manager, which is what this plugin requires - it
    # wraps every ZLE widget that exists at the time it loads, so anything
    # binding widgets afterwards would not be highlighted.
    syntaxHighlighting.enable = true;

    autosuggestion.enable = true;

    # Already the default, but the old .zshrc ran compinit explicitly, so
    # state it rather than leave it to a default that could change.
    enableCompletion = true;

    plugins = [
      # Powerlevel10k straight from nixpkgs, rather than the zinit bootstrap
      # the old dotfiles used - nothing to git clone on first shell start,
      # and the version is pinned by the flake like everything else.
      {
        name = "powerlevel10k";
        src = pkgs.zsh-powerlevel10k;
        file = "share/zsh-powerlevel10k/powerlevel10k.zsh-theme";
      }
    ];

    initContent = lib.mkMerge [
      # The instant prompt has to come before anything that writes to the
      # terminal, so this is ordered ahead of the rest of .zshrc.
      (lib.mkBefore ''
        if [[ -r "''${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-''${(%):-%n}.zsh" ]]; then
          source "''${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-''${(%):-%n}.zsh"
        fi
      '')

      # Prompt styling. Same line the old .zshrc used: ~/.p10k.zsh is written
      # by `p10k configure` and stays a normal writable file, so re-running
      # the wizard does not need a rebuild.
      ''
        [[ ! -f ~/.p10k.zsh ]] || source ~/.p10k.zsh

        # Companion to the et/em aliases above. This one takes a path and
        # opens it as root over TRAMP, which an alias cannot do - hence the
        # `f() { ... }; f` wrapper in the original .bash_aliases.
        ets() {
          emacsclient -nw -cq "/sudo::$1"
        }
      ''

      # Cursor navigation, carried over verbatim from the old .zshrc except
      # for the second sequence on Home/End. zle puts the terminal into
      # application cursor mode while a line is being edited, so those two
      # keys arrive as ESC O H / ESC O F there and as ESC [ H / ESC [ F
      # everywhere else; binding both means they work either way.
      ''
        bindkey '^[[H'    beginning-of-line
        bindkey '^[OH'    beginning-of-line
        bindkey '^[[F'    end-of-line
        bindkey '^[OF'    end-of-line

        bindkey '^[[3~'   delete-char

        # Ctrl+Left / Ctrl+Right jump a word at a time.
        bindkey '^[[1;5D' backward-word
        bindkey '^[[1;5C' forward-word
      ''
    ];
  };

  # --- git -------------------------------------------------
  programs.git = {
    enable = true;
    package = pkgs.gitFull;   # need this for credential-libsecret, send-email, gitk

    userName = "Julian Limburg";
    userEmail = "julian.limburg@gmx.de";

    delta.enable = true;      # or difftastic.enable, not both
    lfs.enable = true;

    aliases = {
      s = "status -sb";
      lg = "log --oneline --graph --decorate";
      fixup = "commit --fixup";
      ri = "rebase -i --autosquash";
    };

    ignores = [ ".direnv/" "result" "result-*" ".envrc.local" ];

    extraConfig = {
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
