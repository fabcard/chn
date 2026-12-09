#!/usr/bin/env bash
# Shared helpers. Sourced by install.sh, never executed directly.

# Variables set here are read by the other modules.
# shellcheck disable=SC2034

# ---------------------------------------------------------------------------
# Output
# ---------------------------------------------------------------------------

if [[ -t 1 && -z "${NO_COLOR:-}" ]]; then
  C_RESET=$'\033[0m'
  C_BOLD=$'\033[1m'
  C_RED=$'\033[31m'
  C_GREEN=$'\033[32m'
  C_YELLOW=$'\033[33m'
  C_BLUE=$'\033[34m'
else
  C_RESET="" C_BOLD="" C_RED="" C_GREEN="" C_YELLOW="" C_BLUE=""
fi

# Warnings are kept so the installer can repeat them at the end.
WARNINGS=()
STEP_N=0

info() { printf '%s[INFO]%s %s\n' "$C_BLUE" "$C_RESET" "$*"; }
ok()   { printf '%s[ OK ]%s %s\n' "$C_GREEN" "$C_RESET" "$*"; }
warn() { WARNINGS+=("$*"); printf '%s[WARN]%s %s\n' "$C_YELLOW" "$C_RESET" "$*" >&2; }
err()  { printf '%s[FAIL]%s %s\n' "$C_RED" "$C_RESET" "$*" >&2; }
die()  { err "$*"; exit 1; }
step() { STEP_N=$((STEP_N + 1)); printf '\n%s==> [%d] %s%s\n' "$C_BOLD" "$STEP_N" "$*" "$C_RESET"; }

# ---------------------------------------------------------------------------
# Prompts
# ---------------------------------------------------------------------------

have_tty() { { : </dev/tty; } 2>/dev/null; }

# Usage: ask_yes_no "Question?" [y|n]
# The second argument is the default answer (n when omitted).
# Returns 0 for yes, 1 for no. Uses the default when there is no terminal
# or when CHN_DEFAULTS=1.
ask_yes_no() {
  local prompt="$1" default="${2:-n}" hint reply

  if [[ "$default" == "y" ]]; then
    hint="[Y/n]"
  else
    hint="[y/N]"
  fi

  if [[ "${CHN_DEFAULTS:-0}" == "1" ]] || ! have_tty; then
    [[ "$default" == "y" ]]
    return
  fi

  while true; do
    read -r -p "$prompt $hint " reply </dev/tty || reply=""
    reply="${reply,,}"
    case "$reply" in
      "") [[ "$default" == "y" ]]; return ;;
      y|yes) return 0 ;;
      n|no) return 1 ;;
      *) echo "Please answer y or n." ;;
    esac
  done
}

# Usage: ask_choice VAR "Question?" default "name[:description]"...
# Shows the options as a numbered menu and stores the chosen name in VAR.
# The answer can be the number or the name. Uses the default when there is
# no terminal or when CHN_DEFAULTS=1.
ask_choice() {
  local var="$1" prompt="$2" default="$3" reply i name label desc
  shift 3
  local options=("$@")

  if [[ "${CHN_DEFAULTS:-0}" == "1" ]] || ! have_tty; then
    printf -v "$var" '%s' "$default"
    return
  fi

  echo "$prompt"
  for i in "${!options[@]}"; do
    name="${options[i]%%:*}"
    desc=""
    [[ "${options[i]}" == *:* ]] && desc="${options[i]#*:}"
    label="${name^}"
    [[ "$name" == "$default" ]] && label+=" (default)"
    printf '  %d) %-20s %s\n' "$((i + 1))" "$label" "$desc"
  done

  while true; do
    read -r -p "Choose [1-${#options[@]}] (default: ${default^}): " reply </dev/tty || reply=""
    reply="${reply,,}"
    if [[ -z "$reply" ]]; then
      printf -v "$var" '%s' "$default"
      return
    fi
    for i in "${!options[@]}"; do
      name="${options[i]%%:*}"
      if [[ "$reply" == "$((i + 1))" || "$reply" == "$name" ]]; then
        printf -v "$var" '%s' "$name"
        return
      fi
    done
    echo "Please choose a number from 1 to ${#options[@]}."
  done
}

# ---------------------------------------------------------------------------
# Backups
# ---------------------------------------------------------------------------

BACKUP_DIR=""

# Copy a file or directory into the backup directory before overwriting it.
backup_path() {
  local target="$1" rel
  [[ -e "$target" || -L "$target" ]] || return 0

  if [[ -z "$BACKUP_DIR" ]]; then
    BACKUP_DIR="$HOME/.config-backup-$(date +%Y%m%d-%H%M%S)"
    mkdir -p "$BACKUP_DIR"
  fi

  rel="${target#"$HOME"/}"
  rel="${rel#/}"
  mkdir -p "$BACKUP_DIR/$(dirname "$rel")"
  cp -a "$target" "$BACKUP_DIR/$rel"
  info "Backed up $target"
}

# ---------------------------------------------------------------------------
# Environment checks
# ---------------------------------------------------------------------------

IS_CACHYOS=0

require_not_root() {
  if [[ $EUID -eq 0 ]]; then
    die "Do not run this installer as root. Run it as your normal user; it uses sudo when needed."
  fi
}

check_distro() {
  local os_id os_id_like

  [[ -r /etc/os-release ]] || die "Cannot read /etc/os-release."
  os_id="$(. /etc/os-release && printf '%s' "${ID:-}")"
  os_id_like="$(. /etc/os-release && printf '%s' "${ID_LIKE:-}")"

  command -v pacman >/dev/null 2>&1 || die "pacman not found. This installer needs an Arch-based system."

  if [[ "$os_id" == "cachyos" ]]; then
    IS_CACHYOS=1
    ok "CachyOS detected."
  elif [[ "$os_id" == "arch" || " $os_id_like " == *" arch "* ]]; then
    warn "This installer was built and tested on CachyOS. Detected: ${os_id:-unknown} (Arch-based)."
    warn "Some packages may only exist in CachyOS repositories and can fail to install here."
    ask_yes_no "Continue anyway?" n || die "Aborted."
  else
    die "Unsupported distribution: ${os_id:-unknown}. This installer needs CachyOS or an Arch-based system."
  fi
}

check_internet() {
  if ! curl -fsS --max-time 10 -o /dev/null https://github.com; then
    die "No internet connection (could not reach github.com)."
  fi
  ok "Internet connection OK."
}

SUDO_KEEPALIVE_PID=""

start_sudo_keepalive() {
  (
    while true; do
      sudo -n true 2>/dev/null || exit
      sleep 50
      kill -0 "$$" 2>/dev/null || exit
    done
  ) </dev/null >/dev/null 2>&1 &
  SUDO_KEEPALIVE_PID=$!
}

stop_sudo_keepalive() {
  if [[ -n "$SUDO_KEEPALIVE_PID" ]]; then
    kill "$SUDO_KEEPALIVE_PID" 2>/dev/null || true
  fi
}

check_sudo() {
  command -v sudo >/dev/null 2>&1 || die "sudo is required."
  info "Asking for sudo access (needed to install packages and enable services)."
  sudo -v || die "Could not get sudo access."
  start_sudo_keepalive
}

# Warn when another desktop or display manager is already present.
check_existing_desktop() {
  local found=() unit session file

  for unit in sddm gdm lightdm lxdm ly plasmalogin; do
    if systemctl is-enabled --quiet "${unit}.service" 2>/dev/null; then
      found+=("display manager: ${unit}")
    fi
  done

  for file in /usr/share/wayland-sessions/*.desktop /usr/share/xsessions/*.desktop; do
    [[ -e "$file" ]] || continue
    session="$(basename "$file" .desktop)"
    case "$session" in
      hyprland*) continue ;;
    esac
    found+=("session: ${session}")
  done

  if (( ${#found[@]} == 0 )); then
    ok "No existing desktop or display manager found."
    return 0
  fi

  warn "Found an existing desktop setup:"
  printf '  - %s\n' "${found[@]}" >&2
  warn "This installer is meant for a system without a desktop."
  warn "Enabling the Noctalia Greeter will disable any display manager listed above."
  ask_yes_no "Continue anyway?" n || die "Aborted."
}
