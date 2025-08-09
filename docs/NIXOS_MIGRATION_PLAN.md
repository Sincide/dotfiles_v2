## NixOS migration plan for Evil Space Dotfiles (no config edits)

This document describes, in detail, how to run these dotfiles on NixOS without changing any of the existing configuration files in `~/dotfiles`. It focuses on a reproducible, declarative setup using NixOS + Home Manager while preserving your current matugen templating workflow and layouts (Hyprland, multi-Waybar, Dunst, Rofi, Kitty, swww, etc.).

This is a planning document only. It does not make any code/config changes.

---

### Objectives
- Maintain all existing configuration files as-is; do not modify templates or generated outputs.
- Provide a Nix-native, reproducible setup that installs the correct packages, services, and autostart behavior.
- Enable gaming and virtualization by default (as requested).
- Start Hyprland (and Niri) from TTY manually (no display manager) with optional greetd/tuigreet profile you can toggle later.
- Keep `~/dotfiles` canonical; Home Manager will link files into `~/.config`.
- Use nixpkgs-unstable with pinned inputs.

### Non-goals
- No rewrite of your configs to be “Nix templated.” Matugen keeps generating outputs the same way as today.
- No change to directory paths referenced by your configs.

---

## High-level architecture

- Full NixOS + Home Manager flake (best practice when you control the host):
  - NixOS modules: system packages, services, hardware, gaming, virtualization, AI.
  - Home Manager module: user apps, `~/.config` linking, user services, autostart.

- Optional later: Home Manager–only profile for non-NixOS hosts.

Rationale: NixOS manages system-wide services (pipewire, portals, NetworkManager, libvirt, Steam) better at the system layer, and Home Manager excels for user-level apps/configs and user services (swww, Waybar, Dunst, wallpaper restore).

---

## Repository invariants (Do not break)

- Keep `~/dotfiles` as canonical path. Your configs refer to it directly.
- Only templates under `config/themes/matugen/templates` should be edited for theming; matugen overwrites generated outputs under `config/ui/*` and elsewhere.
- Do not change Waybar/Hyprland config filenames or locations.
- Keep your scripts in `scripts/` and call them from services rather than duplicating logic in Nix.

---

## Flake design

Suggested structure (new files only; existing files remain untouched):

```
flake.nix
flake.lock
nix/
  modules/
    base.nix            # common NixOS options: users, unfree, fonts, portals, pipewire, NM, bluetooth, etc.
    desktop.nix         # Hyprland desktop bits (no DM), TTY session helpers
    gaming.nix          # steam, gamemode, mangohud, 32-bit gfx
    virtualization.nix  # qemu/libvirt groups & services
    ai.nix              # ollama system service (default on; can toggle)
  home/
    user.nix            # Home Manager user profile (apps, xdg.configFile mappings, user services)
  hosts/
    main/default.nix    # Your main machine (single host)
    vm/default.nix      # Example host configuration for a VM
  overlays/             # Only if we need overrides for packages
```

Flake inputs:
- `nixpkgs` (unstable), `home-manager`
- Optionally `hyprland` flake for up-to-date compositor builds (only if needed)

Outputs:
- `nixosConfigurations.main` and `nixosConfigurations.vm` – compose `base + desktop + gaming + virtualization + ai`
- `homeConfigurations.<user>@<host>` – used only if we keep HM separate (we will prefer integrating HM into the NixOS config so a single `nixos-rebuild` applies both)

Pinning policy:
- Track unstable; bump inputs monthly or when you need a specific fix/feature.
- Record updates via `nix flake update` in VCS.

---

## Package mapping (nixpkgs)

We will map the installer’s package sets to nixpkgs attributes. Names to validate during implementation are indicated with parentheses when uncertain.

- Core desktop: `hyprland`, `waybar`, `dunst`, `rofi-wayland` (rofi-wayland), `grim`, `slurp`, `swappy`, `wl-clipboard`, `swww`, `matugen`, `kitty`, `fish`, `tmux`, `ripgrep`, `fd`, `fzf`, `eza`, `bat`, `jq`, `fastfetch`, `htop`, `btop`, `unzip`, `p7zip`, `unrar`, `brightnessctl`, `libnotify`, `cliphist`
- Fonts: `noto-fonts`, `noto-fonts-emoji`, Nerd fonts (use `nerdfonts` or select subpackages), `ttf-liberation`, `ttf-dejavu`
- Dev: `python3`, `nodejs`, `npm`, `rustc` + `cargo`, `go`, `gcc`, `clang`, `cmake`, `ninja`, `meson`, `git-lfs`, `gh`, `lazygit`, `neovim`
- Optional: `brave` (unfree), `signal-desktop`, `telegram-desktop`, `rclone`, `putty`, `filezilla`, `remmina`, `bitwarden`, `cpu-x`, `gnome-disk-utility`
- Gaming: `steam`, `gamemode`, `mangohud`, `wine`, `winetricks`, `vkd3d`, `corectrl`, `radeontop`, `vulkan-tools`, `mesa-demos`, `ddcutil`
- Virtualization: `qemu_kvm`, `virt-manager`, `libvirt`
- Audio/PipeWire: NixOS modules, not just packages
- Portals: NixOS modules (`xdg.portal`, `xdg-desktop-portal-wlr`, `xdg-desktop-portal-gtk`)
- AI: `ollama`

Enable unfree globally to allow Brave/Steam:
```
nixpkgs.config.allowUnfree = true;
```

---

## System services (NixOS layer)

Enabled by default:
- NetworkManager: `networking.networkmanager.enable = true;`
- PipeWire + WirePlumber: `services.pipewire.enable = true; services.pipewire.wireplumber.enable = true; sound.enable = true;`
- Bluetooth: `hardware.bluetooth.enable = true; services.blueman.enable = true;` (optional Blueman)
- Portals: `xdg.portal.enable = true;` with wlr + gtk portals; ensure hyprland portal
- Gaming: `programs.steam.enable = true; programs.gamemode.enable = true;`
- Virtualization: `virtualisation.libvirtd.enable = true;` and user group membership `kvm`, `libvirt`
- Fonts: install needed font sets; configure defaults
- Ollama (best practice): system service `services.ollama.enable = true;` (centralized models, consistent limits). Provide a simple boolean switch to use a user service instead if you want later.

Hardware (AMD-focused):
- Use NixOS graphics module (or modern replacement) to enable Vulkan/Mesa properly
- Optionally enable OpenCL ROCm if you need it for other workloads

Notes:
- System-wide services remove the need for ad-hoc shell startup and ensure correct startup ordering.

---

## Home Manager (user layer)

Programs managed:
- fish, kitty, hyprland (user integration), niri (user integration), waybar, dunst, rofi, cliphist, tmux, neovim, swww, matugen

Config linking (key point: do not edit your files):
- Use `xdg.configFile` to link the following from `~/dotfiles` into `~/.config`:
  - `config/wm/hypr`
  - `config/wm/niri`
  - `config/ui/waybar`
  - `config/editors/kitty`
  - `config/shell/fish`
  - `config/ui/dunst`
  - `config/ui/rofi`
  - `config/ui/swappy`
  - `config/themes/matugen`
  - `config/themes/gtk/gtk-3.0`
  - `config/themes/gtk/gtk-4.0`

User services (systemd --user):
- `swww-daemon.service` – start at session; prerequisite for wallpaper
- `wallpaper-restore.service` – `ExecStart=~/dotfiles/scripts/theming/wallpaper_manager.sh restore`, `After=swww-daemon.service`
- `waybar-top.service` – `ExecStart=waybar`
- `waybar-bottom.service` – `ExecStart=waybar -c ~/.config/waybar/config-bottom -s ~/.config/waybar/style-bottom.css`
- `waybar-left.service` – `ExecStart=waybar -c ~/.config/waybar/config-left -s ~/.config/waybar/style-left.css` (if used)
- `dunst.service` – `ExecStart=dunst`
- Optional: `ollama.service` (user scope) if you don’t want the system service

Unit tweaks:
- `WantedBy=graphical-session.target`
- `After=graphical-session.target swww-daemon.service`
- Ensure `Restart=on-failure` and `RestartSec=2` for robustness

TTY start (no display manager):
- Always manual start by design: log in on TTY, then run `Hyprland` or `niri`. We will not auto-start the WM. Provide an optional greetd/tuigreet profile you can toggle on later if you change your mind.

---

## Matugen integration

- Install `matugen` via nixpkgs.
- Keep your template model: Only templates are tracked in git; generated outputs are runtime artifacts.
- Wallpaper flow remains unchanged:
  - `swww` sets wallpaper
  - `matugen image --config ~/dotfiles/config/themes/matugen/config.toml <img>` generates colors
  - `scripts/theming/reload_apps.sh` restarts Waybar/Dunst and reloads Hyprland

Pitfalls:
- Nix store is read-only: ensure templates point to writeable outputs (they already do).
- Race conditions: ensure `swww-daemon` starts before `wallpaper-restore`.

---

## Implementation steps (detailed)

1) Prepare a new flake skeleton (no config edits)
   - Add `flake.nix` with inputs `nixpkgs`, `home-manager`.
   - Set `nixpkgs.config.allowUnfree = true;`.
   - Create `nix/modules` and `nix/home` with empty placeholder modules.

2) System base module (`nix/modules/base.nix`)
   - Networking (NetworkManager), PipeWire/WirePlumber, Bluetooth, Portals, Fonts
   - Set timezone/locale if desired
   - Enable unfree

3) Desktop module (`nix/modules/desktop.nix`)
   - Install core desktop packages (Hyprland stack, toolkit tools, terminal, shell, utilities)
   - No DM; provide optional greetd module (disabled by default)

4) Gaming module (`nix/modules/gaming.nix`)
   - Enable Steam and Gamemode; 32-bit GL/Vulkan bits; Mangohud

5) Virtualization module (`nix/modules/virtualization.nix`)
   - Enable libvirt and `virt-manager`; add user to `kvm`, `libvirt` groups

6) AI module (`nix/modules/ai.nix`)
   - Enable Ollama as a system service by default; add switch to disable and use user service instead

7) Home Manager user profile (`nix/home/user.nix`)
   - Install user apps (kitty, waybar, dunst, rofi, swww, matugen, Hyprland and Niri user integrations)
   - `xdg.configFile` mappings from `~/dotfiles` → `~/.config` for all the directories listed above
   - Define user services: swww-daemon, wallpaper-restore, waybar-*, dunst
   - Manual TTY start (no auto-start). Provide greetd/tuigreet module toggled off by default.

8) Host profiles (`nix/hosts/main/default.nix`, `nix/hosts/vm/default.nix`)
   - Compose `base + desktop + gaming + virtualization + ai`
   - Set hostname, users, groups
   - Hardware config is generated by the NixOS graphical installer (`hardware-configuration.nix`)

9) Build/test in VM
   - Install NixOS, clone repo, run:
     ```
     sudo nixos-rebuild switch --flake .#vm
     home-manager switch --flake .#martin@vm
     ```
- Log in on TTY → run `Hyprland` or `niri` (manual by default)
   - Validate: swww daemon, wallpaper restore, matugen generation, multi-Waybar, Dunst, portals/screenshare, audio, Steam, libvirt, Ollama

10) Add documentation & quickstart
   - Add a README section with the commands above
   - Provide toggles documentation for each module

11) Optional CI
   - Add a GitHub/GitLab CI job that runs `nix flake check` and a dry `nixos-rebuild --dry-run` for sample host
   - Scheduled monthly job to run `nix flake update` and open a PR

---

## Do’s and Don’ts

Do:
- Keep all edits outside your existing configs; use HM `xdg.configFile` or systemd services to integrate.
- Use system services for audio, portals, virtualization, and Ollama for reproducibility.
- Use user services for sww daemon, wallpaper restore, Waybar instances, Dunst.
- Pin nixpkgs (unstable) and update regularly (monthly or on-demand) to avoid surprise breakage.

Don’t:
- Don’t write to the Nix store at runtime (matugen should target `~/.config`-managed outputs only).
- Don’t embed absolute `/nix/store/...` paths into your configs.
- Don’t rely on random startup ordering; express dependencies with systemd `After=`, `Wants=`, and appropriate targets.

---

## Pitfalls and workarounds

- Waybar multi-instance ordering: ensure each user unit has explicit paths and uses `After=graphical-session.target swww-daemon.service`, with small delays if needed.
- Screenshare/portals: make sure `xdg-desktop-portal-wlr` and `xdg-desktop-portal-gtk` are enabled, and the Hyprland portal is selected; confirm `XDG_CURRENT_DESKTOP` and portal config.
- GPU drivers: on AMD, prefer RADV; validate Vulkan tools work (`vulkaninfo`, `glxinfo`).
- Libvirt networking: NixOS manages bridge/NAT declaratively; ensure `default` network exists (NixOS handles this if configured).
- Ollama storage: system service stores models under `/var/lib/ollama`; confirm disk space. For user service, models live under `$HOME/.ollama`.
- Fonts: if you rely on font families not in nixpkgs, we’ll add them or use `nerdfonts` with selected subsets.

---

## Workflow

- Daily use:
  - Change wallpaper with your scripts → swww updates, matugen regenerates, apps reload.
  - Start Hyprland or Niri manually from TTY (or enable optional greetd later).

- Making changes to configs:
  - Edit files under `~/dotfiles` as you do today (templates only for matugen-generated outputs).
  - No Nix changes required unless adding/removing packages or services.

- Making changes to packages/services:
  - Edit the corresponding Nix modules or Home Manager file and run `nixos-rebuild switch` / `home-manager switch`.

- Updating nixpkgs:
  ```
  nix flake update
  git add flake.lock
  git commit -m "flake: update inputs"
  ```

- Rollbacks:
  - NixOS: choose previous generation from bootloader or `sudo nixos-rebuild --rollback switch`.
  - Home Manager: `home-manager generations` and `home-manager switch --rollback`.

---

## Acceptance criteria (for VM test)

- Hyprland starts from TTY without a display manager.
- On login, `swww-daemon` is running; wallpaper restore applies last wallpaper.
- Matugen generates colors using your config file; Waybar(s), Dunst, Kitty pick up new colors.
- Multi-Waybar setup runs as separate user units (top, bottom, left where applicable).
- Steam runs; Gamemode and Mangohud available; Vulkan tools succeed.
- Libvirt and `virt-manager` work; user in `kvm` and `libvirt` groups.
- Ollama service active (system service by default) and responsive.
- No edits were made to your original config files; HM only linked them.

---

## Open questions (to finalize before implementation)

1) Keep Hyprland manual start from TTY, or add opt-in auto-start snippet?
2) Provide an optional greetd/tuigreet profile you can toggle later?
3) Any machines where virtualization should be disabled by default?
4) System Ollama by default is proposed. Do you want a simple switch to move it to user-scope per host?
5) Do you want a `hosts/` layout for multiple machines (desktop/laptop/vm) so we can later add host-specific quirks without touching shared modules?

---

## Timeline (estimate)

- Day 1: Flake skeleton; base + desktop modules; package mapping verified
- Day 2: Home Manager profile; config linking; user services; TTY start doc
- Day 3: Gaming + virtualization modules; Ollama module; VM dry run
- Day 4: Polish portal/swww ordering; finalize docs; acceptance test pass

---

## Next step

### Your install flow on NixOS 25.05 (graphical installer, no desktop)

We will support the following flow end-to-end:

1) Download the latest NixOS 25.05 ISO.
2) Use the graphical installer and select the “No desktop” option.
3) Reboot into the fresh NixOS system.
4) Install prerequisites and clone your dotfiles repo:
   ```bash
   sudo nix-env -iA nixpkgs.git
   git clone https://gitlab.com/marerm/dotfiles_v2.git ~/dotfiles
   cd ~/dotfiles
   ```
5) Run a single bootstrap script (to be added later) that:
   - Enables flakes
   - Writes/links `flake.nix` and `hardware-configuration.nix` into `/etc/nixos` (or points to them in-repo)
   - Performs `sudo nixos-rebuild switch --flake .#main` to apply system config (packages, services, gaming, virtualization, ollama system service)
   - Optionally runs `home-manager` if we keep it separate; preferably HM is integrated into NixOS config to avoid extra step
6) Log in on TTY and manually start `Hyprland` or `niri`.
7) Validate user services (swww-daemon, wallpaper-restore, waybar instances, dunst) and theming.

We’ll provide that bootstrap script in the implementation phase; the plan above ensures it performs only declarative steps and keeps your existing config files unchanged.



