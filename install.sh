#!/usr/bin/env bash
#
# CachyOS Hyprland + Noctalia installer
#
# Usage (from a TTY):
#   curl -fsSL https://raw.githubusercontent.com/fabcard/chn/main/install.sh | bash
#
# Undo the installation (asks before each step):
#   curl -fsSL https://raw.githubusercontent.com/fabcard/chn/main/install.sh | bash -s -- --uninstall
#
# Built and tested on CachyOS (no desktop). Other Arch-based systems may work.
#
# Environment variables:
#   CHN_DEFAULTS=1     Never prompt, use the default answer for every question
#   NO_COLOR=1         Print without colors

# Variables set here are read by the modules that install.sh sources.
# shellcheck disable=SC2034
set -euo pipefail

REPO_OWNER="fabcard"
REPO_NAME="chn"
REPO_REF="main"
TARBALL_URL="https://github.com/${REPO_OWNER}/${REPO_NAME}/archive/${REPO_REF}.tar.gz"

# Answers collected by ask_options, used by the modules.
INSTALL_BLUETOOTH=0
INSTALL_SMB=0
INSTALL_WALLPAPERS_MINIMALISTIC=0
INSTALL_WALLPAPERS_DT=0
INSTALL_GREETER_SYNC=0
INSTALL_CHAOTIC=0
HYPR_LAYOUT="scrolling"

# Question numbering for ask_options. OPTION_TOTAL is the number of questions.
OPTION_TOTAL=7
OPTION_N=0
QUESTION=""

SCRIPT_DIR=""
MODE="install"

parse_args() {
  local arg
  for arg in "$@"; do
    case "$arg" in
      --uninstall) MODE="uninstall" ;;
      *)
        echo "Unknown option: $arg" >&2
        echo "Usage: install.sh [--uninstall]" >&2
        exit 2
        ;;
    esac
  done
}

resolve_script_dir() {
  local script_path="${BASH_SOURCE[0]:-}"
  if [[ -n "$script_path" && -f "$script_path" ]]; then
    SCRIPT_DIR="$(cd "$(dirname "$script_path")" && pwd)"
    [[ -f "$SCRIPT_DIR/scripts/lib.sh" ]] || SCRIPT_DIR=""
  fi
}

# When run through "curl | bash", stdin is the script itself. Download the
# whole repository, then run the real installer with stdin attached to the
# terminal so every prompt (including sudo and pacman) works.
bootstrap() {
  local tmp status=0

  command -v curl >/dev/null 2>&1 || { echo "curl is required." >&2; exit 1; }
  command -v tar >/dev/null 2>&1 || { echo "tar is required." >&2; exit 1; }

  tmp="$(mktemp -d)"
  echo "Downloading ${REPO_NAME} (${REPO_REF})..."
  if ! curl -fsSL "$TARBALL_URL" | tar -xz -C "$tmp" --strip-components=1; then
    rm -rf "$tmp"
    echo "Download failed: $TARBALL_URL" >&2
    exit 1
  fi

  if { : </dev/tty; } 2>/dev/null; then
    bash "$tmp/install.sh" "$@" </dev/tty || status=$?
  else
    bash "$tmp/install.sh" "$@" || status=$?
  fi

  rm -rf "$tmp"
  exit "$status"
}

load_module() {
  local file="$SCRIPT_DIR/scripts/$1.sh"
  if [[ ! -f "$file" ]]; then
    echo "Missing module: $file" >&2
    exit 1
  fi
  # shellcheck source=/dev/null
  source "$file"
}

banner() {
  printf '\n%sCachyOS Hyprland + Noctalia installer%s\n' "$C_BOLD" "$C_RESET"
  if [[ "$MODE" == "uninstall" ]]; then
    echo "Undoes the changes made by the installer. Every step asks first."
  else
    echo "Installs Hyprland, Noctalia Shell and Noctalia Greeter with a lean default setup."
    echo "Built and tested on CachyOS (no desktop selected in the installer)."
  fi
  echo
}

# Sets QUESTION to the prompt with its number, e.g. "(2/7) Install ...".
number_question() {
  OPTION_N=$((OPTION_N + 1))
  QUESTION="($OPTION_N/$OPTION_TOTAL) $1"
}

ask_options() {
  step "Options"
  info "Press Enter to accept the default answer (the capital letter in [Y/n] or [y/N])."
  info "Chaotic-AUR is a third-party binary repository (prebuilt AUR packages). It is added after the official ones and trusts its signing key."
  number_question "Add the Chaotic-AUR repository?"
  if ask_yes_no "$QUESTION" y; then
    INSTALL_CHAOTIC=1
  fi
  number_question "Install Bluetooth packages and enable the service?"
  if ask_yes_no "$QUESTION" n; then
    INSTALL_BLUETOOTH=1
  fi
  number_question "Install network share (SMB) support for Nautilus?"
  if ask_yes_no "$QUESTION" n; then
    INSTALL_SMB=1
  fi

  info "Syncing the login screen runs a fixed helper as root. A polkit rule can allow it for your user without a password."
  number_question "Sync wallpaper and colors to the login screen without a password prompt?"
  if ask_yes_no "$QUESTION" y; then
    INSTALL_GREETER_SYNC=1
  fi

  number_question "Download the DT (Derek Taylor) wallpaper pack to ~/Pictures/Wallpapers/DT?"
  if ask_yes_no "$QUESTION" y; then
    INSTALL_WALLPAPERS_DT=1
  fi
  number_question "Download the Minimalistic wallpaper pack to ~/Pictures/Wallpapers/Minimalistic?"
  if ask_yes_no "$QUESTION" n; then
    INSTALL_WALLPAPERS_MINIMALISTIC=1
  fi

  number_question "Which Hyprland layout should be the default?"
  ask_choice HYPR_LAYOUT "$QUESTION" scrolling \
    "dwindle:Each new window splits the focused one in half" \
    "master:One large window beside a stack of smaller ones" \
    "scrolling:Columns on an endless strip that scrolls sideways" \
    "monocle:One window at a time, always full size"
}

yes_no() {
  if [[ "$1" == "1" ]]; then echo yes; else echo no; fi
}

# Shows the answers and asks before anything is changed on the system.
confirm_options() {
  step "Summary"
  printf '  %-28s %s\n' \
    "Chaotic-AUR repository" "$(yes_no "$INSTALL_CHAOTIC")" \
    "Bluetooth" "$(yes_no "$INSTALL_BLUETOOTH")" \
    "SMB support" "$(yes_no "$INSTALL_SMB")" \
    "Login screen sync" "$(yes_no "$INSTALL_GREETER_SYNC")" \
    "DT wallpapers" "$(yes_no "$INSTALL_WALLPAPERS_DT")" \
    "Minimalistic wallpapers" "$(yes_no "$INSTALL_WALLPAPERS_MINIMALISTIC")" \
    "Hyprland layout" "${HYPR_LAYOUT^}"
  echo
  if ! ask_yes_no "Start the installation?" y; then
    info "Aborted. Nothing was changed."
    exit 0
  fi
}

finish() {
  step "Done"
  ok "Installation finished."
  if [[ -n "${BACKUP_DIR:-}" ]]; then
    info "Previous config files were backed up to: $BACKUP_DIR"
  fi
  if (( ${#WARNINGS[@]} )); then
    printf '\n%sWarnings during the installation:%s\n' "$C_YELLOW" "$C_RESET" >&2
    printf '  - %s\n' "${WARNINGS[@]}" >&2
    echo
  fi
  info "Reboot to start the Noctalia Greeter. The Hyprland (UWSM) session is already selected."
  if ask_yes_no "Reboot now?" y; then
    sudo systemctl reboot
  fi
}

uninstall() {
  load_module configs
  load_module services
  load_module uninstall

  banner
  require_not_root
  check_sudo
  run_uninstall
}

main() {
  parse_args "$@"
  resolve_script_dir
  if [[ -z "$SCRIPT_DIR" ]]; then
    bootstrap "$@"
    return
  fi

  load_module lib
  trap stop_sudo_keepalive EXIT

  if [[ "$MODE" == "uninstall" ]]; then
    uninstall
    return
  fi

  banner
  require_not_root
  check_distro
  check_internet
  check_sudo
  check_existing_desktop
  ask_options
  confirm_options

  load_module packages
  load_module services
  load_module configs
  load_module wallpapers

  install_packages
  enable_services
  install_configs
  if [[ "$INSTALL_WALLPAPERS_MINIMALISTIC" == "1" || "$INSTALL_WALLPAPERS_DT" == "1" ]]; then
    install_wallpapers
  fi

  finish
}

main "$@"
