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

  boot.resumeDevice = "/dev/mapper/luks-0da1182b-025a-446f-bd77-e97147eaf5c6";

  networking.hostName = "framework";
  networking.networkmanager.enable = true;
  networking.networkmanager.settings.main.hostname-mode = "none";

  services.avahi = {
    enable = true;
    nssmdns4 = true;
    nssmdns6 = true;
    openFirewall = true;  # UDP 5353
  };

  services.tailscale = {
    enable = true;
  };
  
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
        identity = "go69yux";
        anonymous-identity = "anonymouscat@eduroam.mwn.de";
        ca-cert = "/etc/NetworkManager/certs/eduroam-lrz-ca.pem";
        altsubject-matches = "DNS:radius.lrz.de";
        password = "$EDUROAM_PASSWORD";
      };
      ipv4.method = "auto";
      ipv6.method = "auto";
    };
  };

  # Bluetooth
  hardware.bluetooth.enable = true;

  # stays down until the quickshell toggle powers it
  hardware.bluetooth.powerOnBoot = false;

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

  programs.zsh.shellAliases = {
    nrs = "sudo nixos-rebuild switch --flake ~/nixos-config#framework";
    nrt = "sudo nixos-rebuild test --flake ~/nixos-config#framework";
    nrb = "sudo nixos-rebuild boot --flake ~/nixos-config#framework";
    nup = "nix flake update --flake ~/nixos-config && sudo nixos-rebuild switch --flake ~/nixos-config#framework";
  };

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
  nix.settings.experimental-features = [ "nix-command" "flakes" ];

  # Nothing reclaims store space on its own. 30d keeps a month of generations
  # to roll back to, which is the whole point of them. persistent defaults to
  # true, so a run missed while the laptop was asleep happens at next boot
  # rather than being skipped.
  #
  # This prunes the system profile; the boot menu only shrinks on the next
  # nixos-rebuild. Devshells are safe - nix-direnv keeps its own GC roots.
  nix.gc = {
    automatic = true;
    dates = [ "weekly" ];
    options = "--delete-older-than 30d";
  };
  programs.niri.enable = true;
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

  services.gnome.gcr-ssh-agent.enable = false;
  programs.ssh.startAgent = true;

  services.udev.packages = [ pkgs.brightnessctl ];

  services.pipewire = {
    enable = true;
    alsa.enable = true;
    pulse.enable = true;
  };

  security.rtkit.enable = true;
  services.gvfs.enable = true;
  programs.dconf.enable = true;
  services.upower.enable = true;

  virtualisation.podman = {
    enable = true;
    dockerCompat = true;        # provides a `docker` alias
    defaultNetwork.settings.dns_enabled = true;  # only needed for inter-container DNS
  };
  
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
