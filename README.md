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
    BatteryAlarm.qml             low-battery alerts (20 / 10 / 7 %)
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
| `Mod+P` | quick settings (wifi / bluetooth / volume / brightness) |
| `Mod+D` | calendar |
| `Mod+K` | kdeconnect |
| `Mod+Shift+M` | mirror the internal panel to an external display (toggle) |
| `Mod+Ctrl+Arrow` | focus the monitor in that direction |
| `Mod+Shift+Ctrl+Arrow` | move the focused column to that monitor |

The monitor binds reuse the chords that held the incremental resize binds
(`set-column-width` / `set-window-height`), which went unused next to `Mod+W`.
They had to come from somewhere: niri's `binds {}` block **replaces** the
built-in defaults rather than merging with them, so until these were added
none of niri's ~35 monitor actions were reachable at all, and the only way to
focus a second display was to click a window on it.

Note that `Mod+W` cycles column *width* presets only. With the resize binds
gone there is no window-height bind, which shows up once windows are stacked
into one column with `Mod+Comma` — add `preset-window-heights` plus
`switch-preset-window-height` if that becomes annoying.

The bar itself: click workspaces to switch, click the clock for the calendar,
click the right-hand cluster for quick settings, right-click the bell to silence,
scroll the status cluster to change volume.

## Tailscale: two tailnets at once

Both the company and the personal tailnet are joined simultaneously, so
neither needs a login-server switch.

| | company | personal |
| --- | --- | --- |
| control server | headscale, `vpn.truphysics.com` | Tailscale SaaS |
| CLI | `tailscale` | `tailscale-personal` |
| unit | `tailscaled.service` | `tailscaled-personal.service` |
| socket | `/run/tailscale/tailscaled.sock` | `/run/tailscale-personal/tailscaled.sock` |
| interface | `tailscale0` | `tailscale1` |
| UDP port | 41641 | 41642 |
| state | `/var/lib/tailscale/` | `/var/lib/tailscale-personal/` |

### Day to day

`tailscale-personal` is nothing but `tailscale --socket=/run/tailscale-personal/...`,
so every subcommand works on either instance:

```sh
tailscale status              # company peers
tailscale-personal status     # personal peers, and their 100.x addresses
tailscale-personal ip -4      # this machine's personal address

sudo tailscale-personal down  # leave the personal tailnet; company untouched
sudo tailscale-personal up
```

A bare `tailscale` always means the company instance.

### First-time login

Once, by hand, after the rebuild that adds the unit:

```sh
sudo tailscale-personal up --netfilter-mode=off --accept-dns=false
```

Both flags are preferences, stored in the state file, so they only need to be
given once.

### Why the personal instance is the restricted one

`tailscaled` has no trouble running twice — every piece of per-instance state
is a flag (`--state`, `--socket`, `--port`, `--tun`, all set in the unit). What
does *not* duplicate is tailscale's host-global Linux plumbing, of which there
is exactly one per machine:

- the `ts-input` / `ts-forward` / `ts-postrouting` iptables chains — no
  per-instance suffix, so a second instance managing netfilter would flush and
  rewrite the first's rules. Hence `--netfilter-mode=off`.
- the `100.100.100.100` route in table 52 — the MagicDNS resolver, routable to
  one tun device only. Hence `--accept-dns=false`.
- the `fd7a:115c:a1e0::/48` route — headscale uses the **same** ULA prefix as
  Tailscale SaaS, and a /48 points at one interface.

The company instance owns all three, because it is the one that needs MagicDNS
for internal names under `tailnet.truphysics.com`.

`tailscaled-personal.service` also deliberately has **no `ExecStopPost`**.
Upstream's unit runs `tailscaled --cleanup` on stop, which deletes the ip rules
and `ts-*` chains host-wide rather than per-instance — so stopping the personal
instance would tear the routing out from under the company one.

### Limits of this arrangement

- **No IPv6 to personal peers**, per the shared `/48` above. Use the `100.x`
  IPv4 addresses.
- **No MagicDNS on personal** — `tailscale-personal status` to get IPs.
- The personal instance cannot be an exit node or a subnet router; that is
  what `--netfilter-mode=off` costs. Outbound and ordinary peer-to-peer
  traffic are unaffected.
- IPv4 peer routes are per-`/32` so they coexist, but both tailnets allocate
  out of `100.64.0.0/10`, so a collision is possible — just unlikely.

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
- **The battery alarm routes through `notify-send`, not straight into
  `Notifs`.** That looks like a detour, but `Notifs` owns
  `org.freedesktop.Notifications` for the session, so the alert lands back in
  our own server and inherits `NotifCard` styling, a notification-centre
  entry, and critical-urgency handling for free. It alerts at 20 % (normal),
  10 % and 7 % (both critical, so they survive DND and stay pinned until
  acknowledged); 7 % rather than 5 % because UPower hybrid-sleeps at
  `PercentageCritical=5` and does it silently, which was the whole problem.
  A muted sink still silences the sound — only the toast gets through.
  `qs ipc call shell batteryAlarmTest` fires the lowest alert on demand.
- **Mouse acceleration is set for external mice only** (`accel-speed -0.4`).
  niri's input config is per-device-class, so the `mouse {}` block cannot
  affect the touchpad, which keeps its own defaults in `touchpad {}`.
- **Mirroring is not a niri feature.** niri 26.04 still answers the Mutter
  DisplayConfig mirror request with "Mirroring is not yet supported", so
  `Mod+Shift+M` runs `niri-mirror-toggle` (defined in `home/julian.nix`),
  which puts a fullscreen `wl-mirror` window on the external output. The
  external display stays a real output underneath, with its own workspaces
  hidden behind that window. `--scaling fit` letterboxes the 3:2 panel on a
  16:9 display; swap to `cover` to crop instead.

## Packages pinned to binaries on purpose

Two entries in `home/julian.nix` deliberately avoid the source build, because
both turned a routine `nixos-rebuild` into a multi-hour compile:

- **`anki-bin`, not `anki`.** The source build was broken upstream: orjson
  3.13.0 is a transition shim depending on the renamed `meteorjson`, which
  anki's vendored offline dep cache did not carry, so `uv` could not resolve
  deps inside the sandbox. Fixed in nixpkgs by commit `7ffb86c` ("anki: fix
  build"), which landed on master after the rev pinned here, so `anki` is
  worth revisiting after a `nix flake update`.
- **`libreoffice`, not `libreoffice-qt`.** Hydra builds the GTK variant but
  never the Qt one, so `libreoffice-qt` always compiles from source.

[niri]: https://github.com/YaLTeR/niri
[Quickshell]: https://quickshell.org
