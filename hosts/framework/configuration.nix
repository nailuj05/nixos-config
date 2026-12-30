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

  # Printing: HP Officejet Pro 8600 (IPP Everywhere / AirPrint, no HP driver needed)
  services.printing = {
    enable = true;
    # Discover IPP printers on the LAN automatically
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

  # Instance 1: the company tailnet (headscale at https://vpn.truphysics.com).
  # This is the "primary" - it owns the shared, machine-global bits of tailscale's
  # Linux plumbing: the ts-* iptables chains, the `ip rule` entries at priority
  # 5210-5270, the 100.100.100.100 MagicDNS route, and the fd7a:115c:a1e0::/48
  # IPv6 route. There is exactly one of each of those on a host, so the second
  # instance below is deliberately configured not to fight over them.
  services.tailscale = {
    enable = true;
  };

  # Instance 2: the personal Tailscale SaaS tailnet, running side by side with
  # the company one. tailscaled itself supports this fine - every piece of
  # per-instance state is a flag - so the four things that must differ are:
  #
  #   --state   separate state file, or the two would overwrite each other's keys
  #   --socket  separate control socket, so each `tailscale` CLI talks to one daemon
  #   --port    separate WireGuard UDP port (41641 is taken by instance 1)
  #   --tun     separate tunnel interface (tailscale0 is taken by instance 1)
  #
  # The host-global resources listed above are handled at login time instead,
  # with `--netfilter-mode=off --accept-dns=false` (see the comment at the bottom
  # of this block).
  systemd.services.tailscaled-personal = {
    description = "Tailscale node agent (personal tailnet)";
    wants = [ "network-pre.target" "network-online.target" ];
    after = [
      "network-pre.target"
      "network-online.target"
      "NetworkManager.service"
      "systemd-resolved.service"
      # Start after the company instance so that instance lays down the shared
      # ip rules and netfilter chains first.
      "tailscaled.service"
    ];
    wantedBy = [ "multi-user.target" ];

    # Same PATH the upstream NixOS tailscale module gives tailscaled; kmod is
    # what it uses to modprobe tun.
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

      # Deliberately NO ExecStopPost. The upstream unit runs `tailscaled --cleanup`
      # on stop, which deletes the ip rules and ts-* netfilter chains host-wide
      # rather than only this instance's - so running it here would rip the
      # company instance's routing out from under it. This instance creates none
      # of that (netfilter-mode=off), and its tun device disappears with the
      # process, so there is nothing left to clean up.

      RuntimeDirectory = "tailscale-personal";
      RuntimeDirectoryMode = "0755";
      StateDirectory = "tailscale-personal";
      StateDirectoryMode = "0700";
      CacheDirectory = "tailscale-personal";
      CacheDirectoryMode = "0750";
    };
  };

  # `tailscale` with no --socket always talks to the company daemon, so this is
  # the CLI for the personal one: `tailscale-personal status`, `... ip`, etc.
  #
  # First-time login (run once, by hand, after a rebuild):
  #
  #   sudo tailscale-personal up --netfilter-mode=off --accept-dns=false
  #
  # Both flags are preferences, stored in the state file, so they persist and
  # only need to be given once:
  #
  #   --netfilter-mode=off  tailscale's iptables chains are named ts-input /
  #       ts-forward / ts-postrouting with no per-instance suffix, so a second
  #       instance managing netfilter would flush and rewrite the company
  #       instance's rules. "off" means this instance installs none. The cost is
  #       no SNAT and no inbound filtering on tailscale1, which only matters if
  #       you want this node to be an exit node or a subnet router for the
  #       personal tailnet - outbound and normal peer-to-peer traffic are fine.
  #
  #   --accept-dns=false  MagicDNS resolves through 100.100.100.100, which can
  #       only be routed to one tun device. The company instance owns it, and it
  #       is the one that needs it for internal names under
  #       tailnet.truphysics.com. Use the personal peers' 100.x addresses, or
  #       `tailscale-personal status`, to reach them.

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

    # `tailscale` with no --socket always talks to the company daemon, so this
    # is the CLI for the personal instance: `tailscale-personal status`, etc.
    (writeShellScriptBin "tailscale-personal" ''
      exec ${tailscale}/bin/tailscale \
        --socket=/run/tailscale-personal/tailscaled.sock "$@"
    '')
  ];

  system.stateVersion = "26.05";
}
