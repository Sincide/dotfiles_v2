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
- desktop: add `niri` to system packages for parity with Hyprland
- gaming: switch to `wineWowPackages.full` for 32/64-bit support
- virtualization: install `virt-manager` via packages; parametrize username; add groups to the chosen user
- base: explicitly enable `xdg.portal.wlr`
- bootstrap: created `nix/bootstrap.sh` and removed mixed-location script plan

Errors discovered and fixes
- flake syntax error (unexpected '}', expecting ';' or '=') when running bootstrap
  - Cause: duplicate/experimental second outputs block in `nix/flake.nix` with an inline `${if ...}` expression
  - Fix: removed the duplicate block; kept a single, clean outputs set that defines `nixosConfigurations.{main,vm}` and integrates Home Manager

- HM evaluation error: `function 'anonymous lambda' called without required argument 'pkgs'` at `nix/home/user.nix:1:1`
  - Cause: importing `./home/user.nix` with arguments while HM already injects module args; `pkgs` wasn’t being passed
  - Fix: pass `userName` via `home-manager.extraSpecialArgs`, and import `./home/user.nix` without args in `nix/flake.nix`

- Nix module parity mismatches and missing bits
  - Added `niri` alongside `hyprland` to `nix/modules/desktop.nix`
  - Switched to `wineWowPackages.full` in `nix/modules/gaming.nix` for 32/64-bit wine support
  - Ensured `virt-manager` is installed and `users.users.<name>.extraGroups = ["kvm" "libvirt"]` in `nix/modules/virtualization.nix`
  - Enabled `xdg.portal.wlr` explicitly in `nix/modules/base.nix`

- Bootstrap placement/flow
  - Requirement: keep all Nix assets inside `nix/`
  - Fix: added `nix/bootstrap.sh`; host `main` imports `hardware-configuration.nix` if present; bootstrap copies it from `/etc/nixos` when available
  - If missing or malformed, bootstrap runs `nixos-generate-config --root /` and writes the generated `hardware-configuration.nix` into the repo host dir automatically

- Pure evaluation errors referencing `/home/...` in Home Manager `xdg.configFile`
  - Cause: HM was trying to import out-of-store paths during pure evaluation
  - Fix: use `config.lib.file.mkOutOfStoreSymlink` for each `xdg.configFile.*.source` so HM creates symlinks at activation time without reading files at eval time

- Undefined variable `npm` in desktop package list
  - Cause: nixpkgs exposes Node.js; npm is bundled within nodejs and is not a top-level package attr
  - Fix: removed `npm` from `nix/modules/desktop.nix` package list (Node provides it)

- Nerd fonts packaging change
  - Cause: `nerdfonts` attr deprecated; fonts now under `pkgs.nerd-fonts.*`
  - Fix: replaced `nerdfonts` with `nerd-fonts.jetbrains-mono` in `nix/modules/base.nix`

- xdg-desktop-portal 1.17 evaluation warning
  - Cause: must specify portal backend priority
  - Fix: set `xdg.portal.extraPortals` to include hyprland/wlr/gtk and `xdg.portal.config.common.default = [ "hyprland" "wlr" "gtk" ];` in `nix/modules/base.nix`

- Bootloader failure in VM (systemd-boot) due to missing EFI mount
  - Cause: 'main' profile used on BIOS VM, which tries to install systemd-boot without EFI
  - Fix: bootstrap auto-detects firmware; selects `vm` profile when no EFI is present (GRUB), or overrides a user-selected `main` when EFI is missing

- NixOS assertions during system build
  - `sound.enable` deprecated / overloaded: removed in favor of PipeWire-only setup in `nix/modules/base.nix`
  - Missing boot loader configuration: set safe defaults
    - VM profile: GRUB (BIOS) in `nix/hosts/vm/default.nix`
    - Main profile: `systemd-boot` + `canTouchEfiVariables` in `nix/hosts/main/default.nix`
  - Missing `system.stateVersion`: added `system.stateVersion = "25.05";` in `nix/modules/base.nix`
  - Root filesystem assertion: ensure hardware config import is present for host
    - Importing `/etc/...` from a flake is forbidden under pure evaluation; switched to importing `./hardware-configuration.nix` from the repo host dir
  - Bootstrap now force-copies `/etc/nixos/hardware-configuration.nix` into `nix/hosts/<profile>/hardware-configuration.nix`
  - If missing or malformed, bootstrap runs `nixos-generate-config --root /` and writes the generated `hardware-configuration.nix` into the repo host dir automatically

- Home Manager option `home.stateVersion` missing
  - Symptom: error referencing `home-manager.users.<name>.home.stateVersion` during evaluation
  - Fix: set `home.stateVersion = "25.05";` in `nix/home/user.nix`

Risks / Pitfalls
- Waybar service ordering: keep After dependencies on `swww-daemon.service` and `graphical-session.target`.
- Ollama model storage at `/var/lib/ollama` requires disk space.
- Fonts: consider selecting specific nerdfonts subsets to reduce closure size.


