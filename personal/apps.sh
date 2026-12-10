#!/usr/bin/env bash
# Aplicaciones que uso con este escritorio (fork VichoMatus de iNiR).
#
#   personal/apps.sh                 menú: elegir qué instalar
#   personal/apps.sh --list          ver qué hay y qué ya está instalado
#   personal/apps.sh --all           instalar todo lo que falta
#   personal/apps.sh claude codex    instalar solo esas (por id)
#
# Las herramientas de terminal usan su instalador oficial y quedan en ~/.local
# (sin sudo). Las de escritorio son paquetes de Arch/CachyOS o AUR, vía paru o yay,
# para que se actualicen junto con el sistema.
set -uo pipefail

# id ^ nombre ^ tipo ^ instalación ^ descripción (separados por ^)
#   tipo "script": comando que corre como tu usuario
#   tipo "pkg":    paquetes (repos o AUR) separados por espacio
APPS=(
  "claude^Claude Code^script^curl -fsSL https://claude.ai/install.sh | bash^Agente de Anthropic en la terminal (widget Claude de la barra)"
  "codex^Codex CLI^script^curl -fsSL https://chatgpt.com/codex/install.sh | sh^Agente de OpenAI en la terminal (widget Codex de la barra)"
  "agy^Antigravity CLI (agy)^script^curl -fsSL https://antigravity.google/cli/install.sh | bash^Agente de Google en la terminal (widget Gemini de la barra)"
  "gemini^Gemini CLI^script^npm install -g --prefix \"\$HOME/.local\" @google/gemini-cli^Agente de Gemini en la terminal (requiere nodejs)"
  "claude-desktop^Claude Desktop^pkg^claude-desktop^App de escritorio de Claude"
  "t3code^T3 Code^pkg^t3code-bin^Interfaz de escritorio para agentes de código"
  "antigravity^Antigravity^pkg^antigravity^App de escritorio de Google Antigravity"
  "codex-app^Codex (app de escritorio)^pkg^codex-app-bin^Port de la app de Codex para Linux (no oficial)"
  "zen^Zen Browser^pkg^zen-browser-bin^Navegador; vuelve a correr personal/install.sh tras abrirlo una vez para el ahorro de RAM"
  "vesktop^Vesktop^pkg^vesktop-bin^Discord más liviano y con mejoras"
  "gh^GitHub CLI^pkg^github-cli^Comando gh para GitHub"
  "docker^Docker^pkg^docker docker-compose^Contenedores; se activa bajo demanda (docker.socket) para no gastar RAM"
)

c_ok=$'\033[32m'; c_dim=$'\033[2m'; c_hi=$'\033[36m'; c_warn=$'\033[33m'; c_rst=$'\033[0m'
say() { printf '  %s[apps]%s %s\n' "$c_hi" "$c_rst" "$*"; }
warn() { printf '  %s[apps]%s %s\n' "$c_warn" "$c_rst" "$*" >&2; }

field() { local IFS='^'; read -r -a f <<< "$1"; printf '%s' "${f[$2]}"; }

is_installed() {
    local id="$1"
    case "$id" in
        claude) command -v claude >/dev/null || [[ -x "$HOME/.local/bin/claude" ]] ;;
        codex) command -v codex >/dev/null || [[ -x "$HOME/.local/bin/codex" ]] ;;
        agy) command -v agy >/dev/null || [[ -x "$HOME/.local/bin/agy" ]] ;;
        gemini) command -v gemini >/dev/null || [[ -x "$HOME/.local/bin/gemini" ]] ;;
        claude-desktop) command -v claude-desktop >/dev/null ;;
        t3code) command -v t3code >/dev/null || pacman -Qq t3code-bin t3code-nightly-bin >/dev/null 2>&1 \
                    || compgen -G "$HOME/Applications/T3*Code*.AppImage" >/dev/null ;;
        antigravity) command -v antigravity >/dev/null || [[ -x /opt/antigravity/antigravity ]] ;;
        codex-app) command -v codex-app >/dev/null ;;
        zen) command -v zen-browser >/dev/null ;;
        vesktop) command -v vesktop >/dev/null ;;
        gh) command -v gh >/dev/null ;;
        docker) command -v docker >/dev/null ;;
        *) return 1 ;;
    esac
}

aur_helper() {
    if command -v paru >/dev/null; then echo paru
    elif command -v yay >/dev/null; then echo yay
    fi
}

install_pkgs() {
    local helper; helper="$(aur_helper)"
    if [[ -n "$helper" ]]; then
        "$helper" -S --needed "$@"
    else
        warn "no hay paru ni yay: intento con pacman (los paquetes de AUR fallarán)"
        sudo pacman -S --needed "$@"
    fi
}

after_install() {
    case "$1" in
        docker)
            # Bajo demanda: el daemon arranca solo cuando algo usa Docker.
            sudo systemctl disable --now docker.service 2>/dev/null || true
            sudo systemctl enable --now docker.socket
            if ! id -nG "$USER" | grep -qw docker; then
                sudo usermod -aG docker "$USER" && say "agregado al grupo docker (cierra sesión para que aplique)"
            fi
            ;;
        gemini)
            command -v node >/dev/null || warn "Gemini CLI necesita nodejs: instálalo con 'sudo pacman -S nodejs npm'"
            ;;
    esac
}

install_app() {
    local entry="$1" id name type how
    id="$(field "$entry" 0)"; name="$(field "$entry" 1)"; type="$(field "$entry" 2)"; how="$(field "$entry" 3)"
    if is_installed "$id"; then
        say "$name ya está instalado"
        return 0
    fi
    say "instalando $name..."
    local rc=0
    case "$type" in
        script)
            if [[ "$id" == gemini ]] && ! command -v npm >/dev/null; then
                warn "$name necesita npm (sudo pacman -S nodejs npm); se omite"
                return 1
            fi
            bash -c "$how" || rc=$?
            ;;
        pkg)
            # shellcheck disable=SC2086
            install_pkgs $how || rc=$?
            ;;
    esac
    if [[ $rc -eq 0 ]]; then
        after_install "$id"
        say "${c_ok}$name listo${c_rst}"
    else
        warn "$name falló (código $rc); puedes reintentar con: personal/apps.sh $id"
    fi
    return $rc
}

print_list() {
    local i=1 entry id name desc mark
    for entry in "${APPS[@]}"; do
        id="$(field "$entry" 0)"; name="$(field "$entry" 1)"; desc="$(field "$entry" 4)"
        if is_installed "$id"; then mark="${c_ok}✓${c_rst}"; else mark=" "; fi
        printf '  %s %2d) %-26s %s%s (%s)%s\n' "$mark" "$i" "$name" "$c_dim" "$desc" "$id" "$c_rst"
        i=$((i + 1))
    done
}

find_entry() {
    local entry
    for entry in "${APPS[@]}"; do
        [[ "$(field "$entry" 0)" == "$1" ]] && { printf '%s' "$entry"; return 0; }
    done
    return 1
}

selected=()
case "${1:-}" in
    -h|--help) sed -n '2,11p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; exit 0 ;;
    --list) print_list; exit 0 ;;
    --all) selected=("${APPS[@]}") ;;
    "")
        echo
        say "Aplicaciones disponibles (${c_ok}✓${c_rst} = ya instalada):"
        print_list
        echo
        read -r -p "  Números a instalar (ej: 1 3 5), 'todo', o Enter para saltar: " answer || answer=""
        [[ -z "$answer" ]] && { say "nada que instalar"; exit 0; }
        if [[ "$answer" == todo ]]; then
            selected=("${APPS[@]}")
        else
            for n in $answer; do
                if [[ "$n" =~ ^[0-9]+$ ]] && (( n >= 1 && n <= ${#APPS[@]} )); then
                    selected+=("${APPS[$((n - 1))]}")
                else
                    warn "se ignora '$n'"
                fi
            done
        fi
        ;;
    *)
        for id in "$@"; do
            if entry="$(find_entry "$id")"; then selected+=("$entry"); else warn "no conozco '$id' (ver --list)"; fi
        done
        ;;
esac

failed=0
for entry in "${selected[@]}"; do
    install_app "$entry" || failed=$((failed + 1))
done
[[ $failed -eq 0 ]] || { warn "$failed instalación(es) fallaron"; exit 1; }
