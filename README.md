# framework — NixOS + niri + quickshell

Flake-based NixOS config for the Framework 13. The desktop is [niri]
(scrollable tiling) with a [Quickshell] bar replacing waybar.

## Layout

```
flake.nix                        pinned to the nixpkgs rev this machine installed from
hosts/framework/
  configuration.nix              system config
  hardware-configuration.nix     generated, do not hand-edit
home/
  julian.nix                     home-manager
  niri-config.kdl                niri config (symlinked, not copied)
  wofi-style.css
quickshell/                      the shell itself, all QML
  shell.qml                      entry point: IPC handler + per-screen windows
  services/                      singletons; no UI, just state
    Theme.qml                    every colour/size/duration lives here
    Niri.qml                     niri IPC event stream -> QML properties
    Audio.qml Battery.qml Brightness.qml Bt.qml Net.qml Media.qml
    Notifs.qml                   notification server (replaces mako)
    ShellState.qml               which panel is open, idle-inhibit flag
  ui/                            reusable primitives (Icon, Slider, Toggle, ...)
  bar/                           the top bar and its widgets
  popouts/                       calendar, quick settings, media, notifications, power
  overlays/                      notification toasts
```

## Applying it

Flakes are enabled *by* this config, so the very first build has to opt in
on the command line:

```sh
sudo nixos-rebuild switch \
  --flake ~/nixos-config#framework \
  --extra-experimental-features 'nix-command flakes'
```

After that, plain `sudo nixos-rebuild switch --flake ~/nixos-config#framework`.

> **`/etc/nixos/configuration.nix` is no longer used.** Once you build with
> `--flake`, that file is dead weight — packages added there will silently
> not appear. System packages go in `hosts/framework/configuration.nix`,
> user packages in `home/julian.nix`.
>
> Note that a bare `sudo nixos-rebuild switch` (no `--flake`) still reads
> `/etc/nixos` and would quietly build the *old* pre-flake system. To make
> the bare command do the right thing, symlink the flake into place:
>
> ```sh
> sudo mv /etc/nixos/configuration.nix /etc/nixos/configuration.nix.pre-flake
> sudo ln -s ~/nixos-config/flake.nix /etc/nixos/flake.nix
> ```
>
> `nixos-rebuild` prefers `/etc/nixos/flake.nix` when it exists, so after
> this `sudo nixos-rebuild switch` alone is enough.

Home-manager moves any pre-existing dotfile aside as `*.hm-bak` rather than
failing, so `~/.config/niri/config.kdl` becomes `config.kdl.hm-bak` on the
first switch.

## Editing the shell

`~/.config/quickshell` is an **out-of-store symlink** to `quickshell/` in this
repo, so QML stays editable and no rebuild is needed for shell changes.

Quickshell watches the files, but editors that save by writing a temp file and
renaming it over the original (vim's default, `sed -i`, and others) swap the
inode out from under the watcher, so edits can silently not apply. When in
doubt, force it:

```sh
qs ipc call shell reload
```

Colours, sizes and animation durations are all in `services/Theme.qml` —
change `accent` there and the whole shell follows.

## Keybinds added

| Key | Action |
| --- | --- |
| `Mod+Escape` | power menu (was `wlogout`, which is not installed) |
| `Mod+N` | notification centre |
| `Mod+Shift+N` | silence notifications |
| `Mod+Comma` | quick settings (wifi / bluetooth / volume / brightness) |
| `Mod+Period` | calendar |

The bar itself: click workspaces to switch, click the clock for the calendar,
click the right-hand cluster for quick settings, right-click the bell to silence,
scroll the status cluster to change volume.

## Notable behaviours

- **niri has no Quickshell module.** `services/Niri.qml` tails
  `niri msg --json event-stream` and reshapes the events. It reconnects
  automatically if niri restarts.
- **UPower and BlueZ are required.** Quickshell reads battery over UPower
  (waybar read `/sys` directly) and bluetooth over BlueZ, so
  `services.upower.enable` and `hardware.bluetooth.enable` are both set.
- **Notifications replace mako, and mako is uninstalled.** Keeping it around
  as a fallback did not work: mako ships a D-Bus activation file for
  `org.freedesktop.Notifications`, so the first notification sent during
  login started it before the shell had finished claiming that name, and it
  then held the name for the rest of the session. Uninstalling removes the
  activation file, which is the only way to stop that race. waybar has no
  such file and is still installed.
- Icons that do not resolve fall back to a Nerd Font glyph rather than
  Quickshell's magenta placeholder.

[niri]: https://github.com/YaLTeR/niri
[Quickshell]: https://quickshell.org
