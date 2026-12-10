# cachyos + hyprland + noctalia

Installer for a lean Hyprland desktop with the Noctalia Shell and the Noctalia Greeter, made for a fresh CachyOS install without a desktop.

The look, the keybinds, the animations and the window rules follow the CachyOS Hyprland + Noctalia setup. This project adds an installer for a minimal system, GNOME apps, a wallpaper pack, wallpaper sync to the login screen without a password, and the Bibata cursor.

> Built for CachyOS. Other Arch-based systems may work, but the installer warns you first.

## Install

Run this from a TTY, as your normal user (not root):

```sh
curl -fsSL https://raw.githubusercontent.com/fabcard/chn/main/install.sh | bash
```

Piping a script into a shell runs code you have not read. To read it first:

```sh
curl -fsSL https://github.com/fabcard/chn/archive/refs/heads/main.tar.gz | tar -xz
cd chn-main
less install.sh scripts/*.sh
bash install.sh
```

## Requirements

- CachyOS installed without a desktop environment or window manager.
- A working internet connection and a user with `sudo`.
- Hyprland 0.55 or newer, because the configuration is written in Lua. The installer stops if the version is older.
- On CachyOS, the `cachyos-extra-v3` repository must be enabled. The `noctalia` package comes from it.

## What it does

1. Checks the system: not root, CachyOS or Arch-based, internet, sudo, and no other desktop or display manager (it asks before continuing if it finds one).
2. Asks seven questions and shows a summary. Nothing is changed until you confirm. After that, `pacman` still asks for its own confirmations and `sudo` may ask for your password:
   - Add the Chaotic-AUR repository? (default: yes)
   - Install Bluetooth packages and enable the service? (default: no)
   - Install network share (SMB) support for Nautilus? (default: no)
   - Sync wallpaper and colors to the login screen without a password prompt? (default: yes)
   - Download the DT wallpaper pack to `~/Pictures/Wallpapers/DT`? (default: yes)
   - Download the Minimalistic wallpaper pack to `~/Pictures/Wallpapers/Minimalistic`? (default: no)
   - Which Hyprland layout should be the default? A menu with Dwindle, Master, Scrolling and Monocle, each with a short description (default: Scrolling)
3. Runs a full system update (`pacman -Syu`), installs the packages and downloads the cursor and icon themes.
4. Writes the greetd configuration and enables the services.
5. Installs the configuration files, backing up anything it replaces.

### Packages

- Session: `hyprland`, `uwsm`, `xdg-desktop-portal-hyprland`, `xdg-desktop-portal-gtk`, `noctalia`, `greetd`, `noctalia-greeter`
- System: `pipewire`, `wireplumber`, `pipewire-pulse`, `networkmanager`, `polkit`, `gnome-keyring`, `dconf`, `xdg-utils`
- Clipboard, screenshots and tools: `wl-clipboard`, `grim`, `slurp`, `hyprpicker`, `xorg-xhost`, `btop`, `fastfetch`
- Terminal and theme: `kitty`, `xdg-terminal-exec`, `nwg-look`, `adw-gtk-theme`, `adwaita-icon-theme`, `adwaita-icon-theme-legacy`, `breeze-icons`, `qt6ct`, `qt6-wayland`
- Apps: `nautilus`, `loupe`, `papers`, `gnome-text-editor`, `gnome-calculator`, `pavucontrol`, `decibels`, `showtime`, `brave-origin-bin`
- Disks and files: `gvfs`, `gvfs-mtp`, `udisks2`, `exfatprogs`, `ntfs-3g`, `xdg-user-dirs-gtk`
- Fonts: `inter-font`, `ttf-jetbrains-mono-nerd`, `noto-fonts`, `noto-fonts-cjk`, `noto-fonts-emoji`
- Screenshot editor: `swash` (optional, from the CachyOS repository; its settings are in `~/.config/swash/settings.ini`)
- Optional: `bluez`, `bluez-utils`, `gvfs-smb`

Everything comes from the repositories, except the cursor theme and the MoreWaita icon theme (see below). No AUR helper is installed. If a package is missing from the repositories, the installer only tries the AUR when `paru` or `yay` is already on the system, and it asks first.

### Chaotic-AUR

If you say yes, the installer imports the Chaotic-AUR signing key, installs `chaotic-keyring` and `chaotic-mirrorlist`, and appends `[chaotic-aur]` to the end of `/etc/pacman.conf`. The full system update that follows downloads its database. It is a third-party repository of prebuilt AUR packages, so it adds trust in its maintainers. Because it sits last, CachyOS and Arch repositories win when a package exists in both. Packages missing from the official repositories can then come from it. If the setup fails, the installer warns and continues without it. It also warns when `[multilib]` is not enabled in `/etc/pacman.conf`, which Chaotic-AUR expects. The uninstaller does not remove it; to undo it, delete the `[chaotic-aur]` section from `/etc/pacman.conf` and run `sudo pacman -Rns chaotic-keyring chaotic-mirrorlist`.

### GPU

The installer reads the GPU vendor from the kernel. On AMD or Intel nothing changes. When the proprietary NVIDIA driver is loaded and no AMD or Intel GPU is present (same rule as CachyOS), it adds `GBM_BACKEND`, `EGL_PLATFORM`, `__GLX_VENDOR_LIBRARY_NAME` and `LIBVA_DRIVER_NAME` to `~/.config/uwsm/env`. It warns if `nvidia_drm` modeset is off. Drivers are not installed; the CachyOS installer already does that.

### Cursor

Bibata Modern Ice (dark mode) and Bibata Modern Classic (light mode) are downloaded from the [upstream releases](https://github.com/ful1e5/Bibata_Cursor/releases) (always the latest release, no checksum) and installed to `/usr/share/icons`. Every toolkit searches that folder, and every user can read it, including the greeter, which runs as a different user. If the Ice download fails, the installer uses the Adwaita cursor and keeps going. If the Classic download fails, light mode keeps the dark cursor.

The cursor is applied to Hyprland, GTK, X11 apps, Qt and the login screen (Ice).

The cursor follows the Noctalia theme mode. `~/.config/noctalia/hooks.toml` runs `~/.config/noctalia/hooks/cursor-sync.sh` when Noctalia starts and whenever the mode changes. The script sets `gsettings` (open GTK apps change at once), `hyprctl setcursor` and `XCURSOR_THEME` in the systemd user environment (apps started later). Qt apps that are already open keep the old cursor until restarted. No Noctalia reload is needed.

The folders are not owned by any package. If a package ever ships the same folders, remove them first: `sudo rm -rf /usr/share/icons/Bibata-Modern-Ice /usr/share/icons/Bibata-Modern-Classic`.

### Icons

[MoreWaita](https://github.com/somepaulo/MoreWaita) (always the latest release, no checksum) is downloaded and installed to `/usr/share/icons/MoreWaita`, like the cursors. It adds icons for many apps and inherits from Adwaita, so it is only installed when `adwaita-icon-theme` is present. It becomes the icon theme of GTK 3 and GTK 4 apps. Qt keeps `breeze-dark`. If the download fails, the Adwaita icons stay. A folder that already exists is kept; to update, remove `/usr/share/icons/MoreWaita` and run the installer again.

### Services

`NetworkManager` and `greetd` are enabled (plus `bluetooth` if you chose it). `greetd` is not started right away, because that would end the TTY the installer runs in. The login screen appears after a reboot.

### Configuration

Files are copied to `~/.config`. The installer fills in the keyboard layout (read from the system, default `us`), the browser desktop file, the cursor theme, the default Hyprland layout and the names of the connected monitors (read from `/sys/class/drm`).

- `~/.config/hypr/hyprland.lua` loads one file per topic from `~/.config/hypr/conf/`: `colors`, `variables`, `monitors`, `input`, `look`, `animations`, `misc`, `workspaces`, `rules`, `keybinds` and `autostart`. App names and monitor names live in `variables.lua`. The default layout is `layout` in `look.lua`.
- `~/.config/hypr/xdph.conf`: screen sharing remembers its permission.
- `~/.config/noctalia/`: dark mode, wallpaper folder, the polkit agent, the theme templates (see below) and the cursor hook.
- `~/.config/kdeglobals`: selects the Noctalia color scheme for KDE-framework apps. Created only if it does not exist, because Noctalia may edit it later.
- `~/.config/uwsm/env` and `env-hyprland`: cursor, Qt and Electron variables.
- `~/.config/swash/settings.ini`: Swash preferences, tool sizes and colors.
- `~/.config/kitty/kitty.conf`, `~/.config/gtk-3.0/`, `~/.config/gtk-4.0/`, `~/.config/qt6ct/qt6ct.conf`, `~/.icons/default/index.theme`, `~/.config/xdg-terminals.list` (kitty is the terminal for "Run as a Program" in Nautilus; written only if the file does not exist)
- `~/.config/mimeapps.list`: Brave, Nautilus, Loupe, Showtime, Decibels, Papers and GNOME Text Editor. Entries for apps that are not installed are left out.
- `/etc/greetd/config.toml` and `/var/lib/noctalia-greeter/greeter.toml` for the login screen.

Dark mode is on, with `adw-gtk3-dark` and the MoreWaita icons (on top of Adwaita) for GTK apps, and the Breeze Dark icons for Qt and KDE-framework apps (`breeze-icons`).

### Theme templates

Noctalia colors these apps, and the installer turns the templates on: GTK 3 and GTK 4 (GNOME apps), Qt (through `qt6ct`), KColorScheme (apps built with KDE frameworks, such as EasyEffects), kitty, btop and Hyprland. Community templates for Brave Origin, fastfetch and GNOME Text Editor are on too. Noctalia fetches them from `api.noctalia.dev`, so they need internet on the first theme change. Other templates (other terminals, editors, compositors) are off. Turn them on in Noctalia Settings > Templates if you install those apps.

Qt apps need two things to open dark. `qt6ct` gives the palette to plain Qt apps. The KColorScheme template and `~/.config/kdeglobals` give the colors to apps built with KDE frameworks, which ignore `qt6ct`.

Choices you make later in the Noctalia settings window are saved by Noctalia in `~/.local/state/noctalia/settings.toml`. They take priority over the files in `~/.config/noctalia/`, and the installer never touches that file.

## Gaming

Steam opens on any workspace. Games open on the first workspace after the numbered ones (4 with the default 3 per monitor). It is not persistent, so the bar shows it only while it is in use. The rules match Steam games (`steam_app.*`), `gamescope`, and windows that report themselves as games, and send them to the games workspace. Most of them start fullscreen; the launch splash of a Steam game opens floating and centered. Adaptive sync (`vrr`) and direct scanout are on for fullscreen games only.

Other window rules: Nautilus opens floating, at half the screen width, near the cursor. Calculators, Swash (at least 35% of the screen), the Noctalia settings window, file dialogs and utility windows (pavucontrol, qt6ct, nwg-look and similar) open floating. Picture-in-Picture windows float and stay pinned.

## Keybinds

These are the CachyOS keybinds. `SUPER` is the main key. Run `hyprctl binds` to see them all.

Apps:
- `SUPER + Return`: terminal
- `SUPER + E`: files
- `SUPER + W`: browser
- `SUPER + T`: text editor
- `SUPER + C`: calculator
- `CONTROL + SHIFT + Escape`: btop
- `SUPER + P`: color picker

Noctalia:
- `SUPER + Space`: launcher
- `SUPER + .`: emoji picker
- `SUPER + V`: clipboard history
- `SUPER + X`: control center
- `SUPER + A`: notifications
- `SUPER + Z`: Noctalia settings
- `SUPER + SHIFT + W`: wallpaper picker
- `SUPER + L`: lock screen
- `SUPER + ALT + C`: session menu (lock, log out, reboot, shut down)
- `SUPER + Tab`: window switcher
- `Print`: screenshot of a region, `SUPER + Print`: full screen

Windows:
- `SUPER + Q`: close
- `SUPER + F`: fullscreen, `SUPER + D`: maximize
- `SUPER + ALT + Space`: toggle floating
- `SUPER + SHIFT + J`: switch to the next layout (Dwindle, Master, Scrolling, Monocle). It lasts until you log out; the default is set in `~/.config/hypr/conf/look.lua` (`layout`)
- `SUPER + Escape`: click a window to kill it
- `SUPER + arrows`: move focus (in Monocle: previous or next window), add `SHIFT` to move the window
- `ALT + Tab`: cycle windows
- `SUPER + mouse drag`: move (left button) or resize (right button)
- `SUPER + minus` and `SUPER + equal` (the `+` key, no Shift), or `SUPER` with the keypad `-` and `+`: zoom the screen around the cursor, from 1x to 3x

Layouts. The same keys act differently in each layout, and do nothing where there is no equivalent:

| Keys | Dwindle | Master | Scrolling | Monocle |
|---|---|---|---|---|
| `SUPER + J` | toggle split | | | |
| `SUPER + I` | swap the split | swap with the master | window to its own column | |
| `SUPER + O` | | next orientation | join the previous column, or leave the column | |
| `SUPER + SHIFT + O` | | | join the next column, or leave the column | |
| `SUPER + ALT + left/right` | split ratio | master size | column width (preset sizes) | |
| `SUPER + ALT + up/down` | | add / remove a master | | |

Workspaces and monitors:
- `SUPER + ALT + 1..NUM_WPM`: go to a workspace by number
- `SUPER + CONTROL + 1..NUM_WPM`: go to a workspace of the current monitor
- `SUPER + CONTROL + left/right`: previous or next workspace, `down`: next empty one
- `SUPER + SHIFT + CONTROL + 1..NUM_WPM`: move the window to a workspace of the current monitor, use `ALT` instead of `CONTROL` to stay where you are
- `SUPER + 1..3`: focus monitor 1 to 3, add `SHIFT` to move the window there
- `SUPER + S`: scratchpad, `SUPER + SHIFT + S`: move the window to it

Volume, media and brightness keys work through Noctalia.

The number of workspaces per monitor is `NUM_WPM` in `~/.config/hypr/conf/variables.lua` (3 by default). The number keys cover workspaces 1 to `NUM_WPM`.

## After the install

1. Reboot.
2. At the login screen, the Hyprland (uwsm-managed) session is already selected.
3. Pick a wallpaper in the Noctalia settings.
4. If the Qt theme looks off, open `qt6ct` once, select the `noctalia` color scheme and apply. In the Noctalia settings under Templates, check that GTK 3, GTK 4, Qt, KColorScheme, kitty, btop and Hyprland are on.

## Backups and rerunning

Before replacing a file, the installer copies the old one to `~/.config-backup-YYYYMMDD-HHMMSS/`. Running the installer again is safe: packages already installed are skipped, files that did not change are left alone, and wallpapers you already have are kept.

To restore a file, copy it back from the backup folder. To undo everything at once, see [Uninstall](#uninstall).

## Uninstall

```sh
curl -fsSL https://raw.githubusercontent.com/fabcard/chn/main/install.sh | bash -s -- --uninstall
```

The uninstaller asks before each step:

1. Disables the Noctalia Greeter: `greetd` and the passwordless login screen sync, and removes `greeter.toml`.
2. Moves the config files written by the installer to `~/.config-removed-YYYYMMDD-HHMMSS/`. Nothing is deleted. Files you added yourself in the same folders stay where they are. `~/.config/kdeglobals` and `~/.config/xdg-terminals.list` are kept too, because the installer only creates them when they are missing, so they may be yours.
3. Restores your old files from the oldest `~/.config-backup-*` folder, which holds the files from before the first install.
4. Removes the Bibata cursor themes and the MoreWaita icon theme.

Packages, wallpapers and `~/.local/state/noctalia` are not touched. Remove packages by hand with `sudo pacman -Rns <package>`. If the installer disabled another display manager, enable it again with `sudo systemctl enable <name>.service`.

## Login screen sync

If you answer yes to the sync question, the installer runs `sudo noctalia-greeter passwordless-sync enable "$USER"` and turns on `auto_sync` in `~/.config/noctalia/greeter-sync.toml`. Changing the wallpaper or the theme then updates the login screen without a password prompt. The login screen also uses the synced colors.

The rule written by the greeter only allows its constrained appearance sync, only for your user, and only from an active local session. It needs Noctalia Greeter 1.5.0 or newer. If the command fails, the installer leaves auto-sync off.

To undo it:

```sh
sudo noctalia-greeter passwordless-sync disable "$USER"
rm ~/.config/noctalia/greeter-sync.toml
```

## Options

Set this before `bash`:

- `NO_COLOR=1`: print without colors.
- `CHN_DEFAULTS=1`: never ask questions, use the default answer for each one. With `--uninstall`, this also skips the first confirmation, so use it with care.

```sh
curl -fsSL https://raw.githubusercontent.com/fabcard/chn/main/install.sh | CHN_DEFAULTS=1 bash
```

## Troubleshooting

- **Black screen or no login screen:** press `Ctrl + Alt + F2`, log in, then run `sudo systemctl disable greetd` and reboot.
- **Check the Noctalia config:** `noctalia config validate`
- **Hyprland too old:** run `sudo pacman -Syu` and try again. The installer needs 0.55 or newer.
- **`noctalia` not found:** the `cachyos-extra-v3` repository is missing from `/etc/pacman.conf`, or the CPU does not support x86-64-v3.
- **Wrong monitor name or no workspaces:** run `hyprctl monitors` and edit `MONITOR1` in `~/.config/hypr/conf/variables.lua`.

## Development

Every push runs two GitHub Actions workflows:

- `ShellCheck`: `shellcheck -x -S warning` on `install.sh`, `scripts/*.sh` and the Noctalia hook scripts.
- `Checks`: `bash -n` on every shell script, a parse of every `.toml` file under `configs/`, a syntax check of every `.lua` file with `luac5.4 -p`, and a check for empty files.

## Credits

- [Hyprland](https://hypr.land/) and its [wiki](https://wiki.hypr.land/)
- [Noctalia](https://docs.noctalia.dev/)
- The [CachyOS Hyprland + Noctalia setup](https://github.com/CachyOS/cachyos-hypr-noctalia): keybinds, animations, window rules, colors, look and miscellaneous settings, adapted here.
- [Bibata Cursor](https://github.com/ful1e5/Bibata_Cursor) by ful1e5, downloaded at install time.
- Wallpapers (optional downloads): [minimalistic-wallpaper-collection](https://github.com/DenverCoder1/minimalistic-wallpaper-collection) and [DT wallpapers](https://gitlab.com/dwt1/wallpapers). The images belong to their original artists.

## License

The installer and the files written for this project are under the MIT license. See [LICENSE](LICENSE). The files adapted from the CachyOS setup keep the license of the original project, so check its repository before reusing them.
