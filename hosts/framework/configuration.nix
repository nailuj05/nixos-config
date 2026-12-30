{ config, pkgs, ... }:

{
  imports = [
    ./hardware-configuration.nix
  ];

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

  services.flatpak.enable = true;

  # Printing: HP Officejet Pro 8600 (IPP Everywhere / AirPrint, no HP driver needed)
  services.printing = {
    enable = true;
    browsing = true;
  };

  hardware.printers.ensurePrinters = [
    {
      name = "OfficejetPro8600";
      description = "HP Officejet Pro 8600";
      location = "LAN";
      deviceUri = "ipp://HPD81061.local:631/ipp/printer";
      model = "everywhere";
      ppdOptions = {
        PageSize = "A4";
      };
    }
  ];
  hardware.printers.ensureDefaultPrinter = "OfficejetPro8600";

  # Company tailnet. Owns the host-global plumbing (ts-* chains, ip rules,
  # MagicDNS route); see README.
  services.tailscale = {
    enable = true;
  };

  # Personal tailnet, second instance. Login once with:
  #   sudo tailscale-personal up --netfilter-mode=off
  systemd.services.tailscaled-personal = {
    description = "Tailscale node agent (personal tailnet)";
    wants = [ "network-pre.target" "network-online.target" ];
    after = [
      "network-pre.target"
      "network-online.target"
      "NetworkManager.service"
      "systemd-resolved.service"
      "tailscaled.service"
    ];
    wantedBy = [ "multi-user.target" ];

    path = with pkgs; [ procps getent kmod coreutils findutils gnugrep gnused ];

    serviceConfig = {
      Type = "notify";
      Restart = "on-failure";
      ExecStart = ''
        ${pkgs.tailscale}/bin/tailscaled \
          --state=/var/lib/tailscale-personal/tailscaled.state \
          --socket=/run/tailscale-personal/tailscaled.sock \
          --port=41642 \
          --tun=tailscale1
      '';

      # Let this instance register its MagicDNS with resolved, the way the
      # company instance does on tailscale0. Setting resolved's per-link config
      # from outside does not survive - tailscaled pushes its own config shortly
      # after the unit reports ready and wipes it. This tailnet publishes no
      # global resolvers, so it registers scoped (-DefaultRoute) and cannot
      # shadow company resolution. The pref persists in tailscaled.state, so
      # this only matters for a fresh state dir; `-` keeps a pre-login failure
      # from tripping Restart.
      ExecStartPost = [
        "-${pkgs.tailscale}/bin/tailscale --socket=/run/tailscale-personal/tailscaled.sock set --accept-dns=true"
      ];

      # No ExecStopPost: `tailscaled --cleanup` tears down the ip rules and
      # ts-* chains host-wide, which would break the company instance.
      RuntimeDirectory = "tailscale-personal";
      RuntimeDirectoryMode = "0755";
      StateDirectory = "tailscale-personal";
      StateDirectoryMode = "0700";
      CacheDirectory = "tailscale-personal";
      CacheDirectoryMode = "0750";
    };
  };

  services.mullvad-vpn = {
    enable = true;
    gui.enable = true;
  };
  services.resolved.enable = true;
  
  environment.etc."NetworkManager/certs/eduroam-lrz-ca.pem".source =
    pkgs.writeText "eduroam-lrz-ca.pem" ''
    -----BEGIN CERTIFICATE-----
    MIIC9DCCAnqgAwIBAgIUGgq70xGtloAJ1YHZRzKaYm6E4SAwCgYIKoZIzj0EAwIw
    WDELMAkGA1UEBhMCREUxHjAcBgNVBAoMFUxlaWJuaXotUmVjaGVuemVudHJ1bTEp
    MCcGA1UEAwwgTGVpYm5pei1SZWNoZW56ZW50cnVtIGVkdXJvYW0gQ0EwIBcNMjYw
    OTExMTU1NDI4WhgPMjA1NjA5MDMxNTU0MjhaMFgxCzAJBgNVBAYTAkRFMR4wHAYD
    VQQKDBVMZWlibml6LVJlY2hlbnplbnRydW0xKTAnBgNVBAMMIExlaWJuaXotUmVj
    aGVuemVudHJ1bSBlZHVyb2FtIENBMHYwEAYHKoZIzj0CAQYFK4EEACIDYgAEULTQ
    PT3hn8i9zfGayeoWRKOl33bYMOGKHgaL2wHAeLgr30LG6/t/1alF3/4wqCOU9mg/
    dTkSHePPjl2cQYAO764Bcps4FPlbVqCcNsZKPMVsfXoXHvCTkXltqqigho1vo4IB
    ATCB/jASBgNVHRMBAf8ECDAGAQH/AgEBMBYGA1UdJQEB/wQMMAoGCCsGAQUFBwMB
    MIGwBgNVHR4BAf8EgaUwgaKgbjAPgg1yYWRpdXMubHJ6LmRlMBykGjAYMRYwFAYD
    VQQDDA1yYWRpdXMubHJ6LmRlMBeBFWVkdXJvYW1AcmFkaXVzLmxyei5kZTAJhgdJ
    TlZBTElEMAWIAwAAADASoBAGAwAAAKAJDAdJTlZBTElEoTAwCocIAAAAAAAAAAAw
    IocgAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAwHQYDVR0OBBYEFAFj
    G2gLl4tV5QzAzZDEdJQjD2eDMAoGCCqGSM49BAMCA2gAMGUCMQDmvAIYhJaETDDN
    KVq3k5o9SFGY2XD1Su8F77RkeHJc6ZAa93xIhwlnjbvqd1thvT0CMDIAGS/bdCsG
    94iGtJ0ODqKXPPuCi7wNgGNSvv+631tXLrA2lhDGa20A1+dA+wAByw==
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
        identity = "go69yux@eduroam.mwn.de";
        anonymous-identity = "anon26wpasup@eduroam.mwn.de";
        ca-cert = "/etc/NetworkManager/certs/eduroam-lrz-ca.pem";
        domain-suffix-match = "radius.lrz.de";
        password = "$EDUROAM_PASSWORD";
      };
      ipv4.method = "auto";
      ipv6.method = "auto";
    };
  };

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

  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 30d";
  };
  
  # discord fix
  nixpkgs.overlays = [
    (final: prev: {
      discord = prev.discord.override {
        unwrappedDiscord = prev.discord.passthru.unwrappedDiscord.overrideAttrs (old: {
          nativeBuildInputs = (old.nativeBuildInputs or [ ]) ++ [ prev.jq ];
          postInstall = (old.postInstall or "") + ''
            info="$out/opt/Discord/resources/build_info.json"
            jq --arg root "$out/opt/Discord/modules" \
               '. + { disableUpdater: true, localModulesRoot: $root }' \
               "$info" > "$info.new"
            mv "$info.new" "$info"
          '';
        });
      };
    })
  ];

  nix.settings.experimental-features = [ "nix-command" "flakes" ];

  # `nix develop` registers no GC root, and --delete-older-than only prunes
  # profile generations: unrooted dev-shell closures are swept immediately.
  # Projects with an .envrc get a root from nix-direnv; these keep the build
  # inputs of shells entered by hand alive too, so re-entering one does not
  # re-download its whole closure (framemate's alone is 4.8 GiB).
  nix.settings.keep-outputs = true;
  nix.settings.keep-derivations = true;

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

    # CLI for the personal tailscaled; bare `tailscale` means the company one.
    (writeShellScriptBin "tailscale-personal" ''
      exec ${tailscale}/bin/tailscale \
        --socket=/run/tailscale-personal/tailscaled.sock "$@"
    '')
  ];

  system.stateVersion = "26.05";
}
