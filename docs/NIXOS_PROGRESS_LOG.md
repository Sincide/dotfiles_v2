## NixOS migration progress log

Running log of actions, decisions, todos, and issues. This complements the plan in `NIXOS_MIGRATION_PLAN.md`.

### Scope
- Keep existing dotfiles untouched
- New `nix/` scaffold only
- Manual TTY start for Hyprland/Niri
- Gaming + virtualization enabled by default
- System Ollama by default; switch possible later

---

### 2025-08-09

Done
- Created `nix/flake.nix` with NixOS + Home Manager integrated, hosts `main` and `vm`.
- Added modules:
  - `nix/modules/base.nix`: unfree, NM, PipeWire/WirePlumber, Bluetooth, portals, fonts
  - `nix/modules/desktop.nix`: core desktop packages, no DM
  - `nix/modules/gaming.nix`: Steam, Gamemode, tooling
  - `nix/modules/virtualization.nix`: libvirtd, virt-manager, groups
  - `nix/modules/ai.nix`: system Ollama enabled
- Added Home Manager profile `nix/home/user.nix`:
  - Links `~/dotfiles/config/*` into `~/.config` via `xdg.configFile`
  - User services: swww-daemon, wallpaper-restore, waybar-top/bottom/left, dunst
- Added hosts:
  - `nix/hosts/main/default.nix` (placeholder; import hardware config later)
  - `nix/hosts/vm/default.nix` (placeholder)
- Updated plan to reflect manual TTY start (Hyprland & Niri), greetd optional, single host + VM, NixOS 25.05 graphical installer flow.

Notes
- Hardware configs must be imported per host after installation (`/etc/nixos/hardware-configuration.nix`).
- HM is integrated into NixOS; one `nixos-rebuild` applies both system + user.

Next
- Add bootstrap script inside `nix/` only (keep Nix assets contained). Script should copy `/etc/nixos/hardware-configuration.nix` into `nix/hosts/<profile>/` if present and run `nixos-rebuild switch --flake nix#<profile>`.
- Validate package attribute names on a VM build; adjust if any mismatches.
- Add optional `greetd` module (disabled by default).

Fixes/Adjustments
- bootstrap: created `nix/bootstrap.sh` and removed mixed-location script plan
- desktop: add `niri` to system packages for parity with Hyprland
- gaming: switch to `wineWowPackages.full` for 32/64-bit support
- virtualization: install `virt-manager` via packages; parametrize username; add groups to the chosen user
- base: explicitly enable `xdg.portal.wlr`

Risks / Pitfalls
- Waybar service ordering: keep After dependencies on `swww-daemon.service` and `graphical-session.target`.
- Ollama model storage at `/var/lib/ollama` requires disk space.
- Fonts: consider selecting specific nerdfonts subsets to reduce closure size.


