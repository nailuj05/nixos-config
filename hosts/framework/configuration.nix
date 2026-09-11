{ config, pkgs, ... }:

{
  imports = [
    ./hardware-configuration.nix
  ];

  # Use the systemd-boot EFI boot loader.
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  boot.initrd.luks.devices."luks-0da1182b-025a-446f-bd77-e97147eaf5c6".device =
    "/dev/disk/by-uuid/0da1182b-025a-446f-bd77-e97147eaf5c6";

  # Hibernate. The swap partition (34G, larger than the 31G of RAM) lives
  # inside the LUKS container unlocked just above, so the mapper node exists
  # by the time systemd-hibernate-resume runs in the initrd. This puts
  # resume= on the kernel command line, which makes the generator order the
  # resume service after that device unit. Without it, resume falls back to
  # the HibernateLocation EFI variable - that works with systemd 260, but it
  # is not something worth relying on for something this hard to debug.
  boot.resumeDevice = "/dev/mapper/luks-0da1182b-025a-446f-bd77-e97147eaf5c6";

  networking.hostName = "framework";
  networking.networkmanager.enable = true;
  networking.networkmanager.settings.main.hostname-mode = "none";

  # eduroam (LRZ / Munich Scientific Network), from the eduroam CAT installer.
  # The CA cert has to live under /etc: wpa_supplicant runs with
  # ProtectHome=true, so any path under /home is invisible to it and PEAP
  # dies with "Failed to initialize SSL" before credentials are ever sent.
  # Inlined rather than kept as a sibling file so the flake has nothing
  # untracked to trip over.
  environment.etc."NetworkManager/certs/eduroam-lrz-ca.pem".source =
    pkgs.writeText "eduroam-lrz-ca.pem" ''
    -----BEGIN CERTIFICATE-----
    MIIDwzCCAqugAwIBAgIBATANBgkqhkiG9w0BAQsFADCBgjELMAkGA1UEBhMCREUx
    KzApBgNVBAoMIlQtU3lzdGVtcyBFbnRlcnByaXNlIFNlcnZpY2VzIEdtYkgxHzAd
    BgNVBAsMFlQtU3lzdGVtcyBUcnVzdCBDZW50ZXIxJTAjBgNVBAMMHFQtVGVsZVNl
    YyBHbG9iYWxSb290IENsYXNzIDIwHhcNMDgxMDAxMTA0MDE0WhcNMzMxMDAxMjM1
    OTU5WjCBgjELMAkGA1UEBhMCREUxKzApBgNVBAoMIlQtU3lzdGVtcyBFbnRlcnBy
    aXNlIFNlcnZpY2VzIEdtYkgxHzAdBgNVBAsMFlQtU3lzdGVtcyBUcnVzdCBDZW50
    ZXIxJTAjBgNVBAMMHFQtVGVsZVNlYyBHbG9iYWxSb290IENsYXNzIDIwggEiMA0G
    CSqGSIb3DQEBAQUAA4IBDwAwggEKAoIBAQCqX9obX+hzkeXaXPSi5kfl82hVYAUd
    AqSzm1nzHoqvNK38DcLZSBnuaY/JIPwhqgcZ7bBcrGXHX+0CfHt8LRvWurmAwhiC
    FoT6ZrAIxlQjgeTNuUk/9k9uN0goOA/FvudocP05l03Sx5iRUKrERLMjfTlH6VJi
    1hKTXrcxlkIF+3anHqP1wvzpesVsqXFP6st4vGCvx9702cu+fjOlbpSD8DT6Iavq
    jnKgP6TeMFvvhk1qlVtDRKgQFRzlAVfFmPHmBiiRqiDFt1MmUUOyCxGVWOHAD3bZ
    wI18gfNycJ5v/hqO2V81xrJvNHy+SE/iWjnX2J14np+GPgNeGYtEotXHAgMBAAGj
    QjBAMA8GA1UdEwEB/wQFMAMBAf8wDgYDVR0PAQH/BAQDAgEGMB0GA1UdDgQWBBS/
    WSA2AHmgoCJrjNXyYdK4LMuCSjANBgkqhkiG9w0BAQsFAAOCAQEAMQOiYQsfdOhy
    NsZt+U2e+iKo4YFWz827n+qrkRk4r6p8FU3ztqONpfSO9kSpp+ghla0+AGIWiPAC
    uvxhI+YzmzB6azZie60EI4RYZeLbK4rnJVM3YlNfvNoBYimipidx5joifsFvHZVw
    IEoHNN/q/xWA5brXethbdXwFeilHfkCoMRN3zUA7tFFHei4R40cR3p1m0IvVVGb6
    g1XqfMIpiRvpb7PO4gWEyS8+eIVibslfwXhjdFjASBgMmTnrpMwatXlajRWc2BQN
    9noHV8cigwUtPJslJj0Ys6lDfMjIq2SPDqO/nBudMNva0Bkuqjzx+zOAduTNrRlP
    BSeOE6Fuwg==
    -----END CERTIFICATE-----
  '';

  # The password is not in this file. It is read at activation from
  # EDUROAM_PASSWORD in the environment file below, which lives outside the
  # Nix store - everything in /nix/store is world-readable. The generated
  # profile lands in /run with UMask=0177, so it is root-only.
  #
  # That file is deliberately not declarative: recreate it before the first
  # rebuild on a fresh install, or the profile gets an empty password.
  networking.networkmanager.ensureProfiles = {
    environmentFiles = [ "/var/lib/nm-secrets/eduroam.env" ];
    profiles.eduroam = {
      connection = {
        id = "eduroam";
        type = "wifi";
        uuid = "e258b0f6-908f-4e33-8644-390888bea36e";
        autoconnect = true;
        autoconnect-priority = 10;
      };
      wifi = {
        ssid = "eduroam";
        mode = "infrastructure";
      };
      wifi-security.key-mgmt = "wpa-eap";
      "802-1x" = {
        eap = "peap";
        phase2-auth = "mschapv2";
        # Bare kennung, no realm - this is what actually authenticates
        # against the LRZ RADIUS servers.
        identity = "go69yux";
        anonymous-identity = "anonymouscat@eduroam.mwn.de";
        ca-cert = "/etc/NetworkManager/certs/eduroam-lrz-ca.pem";
        # Do not drop this: it is what stops a rogue AP advertising
        # "eduroam" from collecting the MSCHAPv2 handshake.
        altsubject-matches = "DNS:radius.lrz.de";
        password = "$EDUROAM_PASSWORD";
      };
      ipv4.method = "auto";
      ipv6.method = "auto";
    };
  };

  # Quickshell's Bluetooth module talks to BlueZ over DBus; without this
  # there is no adapter for it to find.
  hardware.bluetooth.enable = true;
  hardware.bluetooth.powerOnBoot = true;

  time.timeZone = "Europe/Berlin";
  i18n.defaultLocale = "en_US.UTF-8";

  i18n.extraLocaleSettings = {
    LC_ADDRESS = "de_DE.UTF-8";
    LC_IDENTIFICATION = "de_DE.UTF-8";
    LC_MEASUREMENT = "de_DE.UTF-8";
    LC_MONETARY = "de_DE.UTF-8";
    LC_NAME = "de_DE.UTF-8";
    LC_NUMERIC = "de_DE.UTF-8";
    LC_PAPER = "de_DE.UTF-8";
    LC_TELEPHONE = "de_DE.UTF-8";
    LC_TIME = "de_DE.UTF-8";
  };

  services.xserver.xkb = {
    layout = "de";
    variant = "";
  };
  console.keyMap = "de";

  users.users."julian" = {
    isNormalUser = true;
    description = "Julian";
    extraGroups = [ "networkmanager" "wheel" "video" ];
    shell = pkgs.zsh;
    packages = with pkgs; [ ];
  };
  programs.zsh.enable = true;

  # Rebuild shortcuts. These live at system level rather than in
  # home-manager so they do not fight with a personal ~/.zshrc.
  programs.zsh.shellAliases = {
    nrs = "sudo nixos-rebuild switch --flake ~/nixos-config#framework";
    nrt = "sudo nixos-rebuild test --flake ~/nixos-config#framework";
    nrb = "sudo nixos-rebuild boot --flake ~/nixos-config#framework";
    # Bump flake inputs, then switch.
    nup = "nix flake update --flake ~/nixos-config && sudo nixos-rebuild switch --flake ~/nixos-config#framework";
  };

  # Shell functions (aliases cannot hold multi-line bodies). Carried over
  # verbatim from dotfiles/zsh/.zshrc.
  programs.zsh.interactiveShellInit = ''
    sshstart() {
      eval "$(ssh-agent -s)" >/dev/null
      ssh-add -t 300 ~/.ssh/id_ed25519
    }

    sshend() {
      ssh-agent -k >/dev/null
    }

    sshstatus() {
      ssh-add -l
    }

    # `cd` is aliased to zoxide's `z` below, so the init has to run first.
    if command -v zoxide >/dev/null; then
      eval "$(zoxide init zsh)"
      alias cd=z
    fi
  '';

  nixpkgs.config.allowUnfree = true;

  # This config is a flake, so the tooling that builds it needs these.
  nix.settings.experimental-features = [ "nix-command" "flakes" ];

  programs.niri.enable = true;

  # The daemon only; the KDE tray indicator and the Plasma applet are
  # not used - quickshell/popouts/KdeConnectPanel.qml is the frontend.
  # This module is also what opens TCP/UDP 1714-1764, which the
  # protocol needs and the firewall would otherwise drop.
  #
  # This is the off switch for the whole feature: set it to false and the
  # daemon, the firewall holes and the bar button all go away - the shell
  # hides its KDE Connect item once it sees the daemon is not on the bus.
  # Mod+K still opens the panel, which will say it is not running.
  programs.kdeconnect.enable = true;

  services.greetd = {
    enable = true;
    settings.default_session = {
      # --user pre-fills the username field, so login is just the password.
      command = "${pkgs.tuigreet}/bin/tuigreet --time --user julian --cmd niri-session";
      user = "greeter";
    };
  };

  security.polkit.enable = true;
  services.gnome.gnome-keyring.enable = true;
  security.pam.services.greetd.enableGnomeKeyring = true;

  # gnome-keyring still handles app secrets and PKCS#11, but its SSH agent
  # is off: gcr-ssh-agent only ever asks for key passphrases through the
  # graphical gnome-keyring prompter, which is wrong for a terminal-first
  # setup. Plain ssh-agent takes over instead, and since
  # programs.ssh.enableAskPassword is false there is no SSH_ASKPASS for ssh
  # to fall back to, so it reads the passphrase from the tty.
  #
  # These two cannot both be on - the gcr-ssh-agent module asserts against
  # it, since only one agent can own SSH_AUTH_SOCK.
  services.gnome.gcr-ssh-agent.enable = false;
  programs.ssh.startAgent = true;

  # brightnessctl writes to /sys/class/backlight. Its own udev rules chgrp
  # that file to "video", which is why julian is in that group above.
  services.udev.packages = [ pkgs.brightnessctl ];

  services.pipewire = {
    enable = true;
    alsa.enable = true;
    pulse.enable = true;
  };

  # Without this pipewire's threads run at normal priority and audio breaks
  # up under load - none of the pipewire threads had rtprio set before.
  security.rtkit.enable = true;

  # nautilus needs gvfs for trash, network shares and MTP; without it the
  # file manager silently loses all of that.
  services.gvfs.enable = true;

  # GTK apps (and home-manager's gtk module) store settings in dconf.
  programs.dconf.enable = true;

  # Quickshell's battery widget reads UPower over DBus rather than poking at
  # /sys/class/power_supply the way waybar did, so the daemon has to exist.
  services.upower.enable = true;

  xdg.portal = {
    enable = true;
    extraPortals = [ pkgs.xdg-desktop-portal-gtk ];
  };

  fonts.packages = with pkgs; [
    noto-fonts
    noto-fonts-color-emoji
    nerd-fonts.jetbrains-mono
  ];

  environment.systemPackages = with pkgs; [
    git
    vim

    claude-code
    python3
    fastfetch
    zoxide
    bc
    xwayland-satellite
    kitty
    fuzzel
    quickshell

    waybar
    swaylock
    swayidle
    brightnessctl
    playerctl
    wl-clipboard
    polkit_gnome
    firefox
  ];

  system.stateVersion = "26.05";
}
