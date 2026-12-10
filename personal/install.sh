#!/usr/bin/env bash
# Capa personal de VichoMatus sobre iNiR.
#
# Copia personal/home/ a $HOME (scripts, servicio de energía, Modo Tele,
# widgets de uso, extensión de Gemini) y, si corresponde, fusiona
# personal/inir-overrides.json en ~/.config/inir/config.json.
#
# Lo llama ./setup install (al final de la copia de archivos) y ./setup update.
# También se puede ejecutar a mano:
#   personal/install.sh            copia archivos; no toca config.json
#   personal/install.sh --config   además fusiona los overrides en config.json
#   personal/install.sh --dry-run  muestra qué cambiaría
#
# Los archivos que ya existen y son distintos se respaldan antes en
# ~/.local/state/inir-personal-backups/<fecha>/.
set -euo pipefail

PERSONAL_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
SRC="${PERSONAL_DIR}/home"
XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
INIR_CONFIG="${XDG_CONFIG_HOME}/inir/config.json"
BACKUP_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/inir-personal-backups/$(date +%Y%m%d-%H%M%S)"

merge_config=false
dry_run=false
# En la primera instalación de iNiR se aplican los ajustes personales.
[[ "${INSTALL_FIRSTRUN:-false}" == true ]] && merge_config=true
for arg in "$@"; do
    case "$arg" in
        --config) merge_config=true ;;
        --no-config) merge_config=false ;;
        --dry-run) dry_run=true ;;
        -h|--help) sed -n '2,16p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; exit 0 ;;
        *) echo "Opción desconocida: $arg" >&2; exit 2 ;;
    esac
done

say() { printf '  \033[36m[personal]\033[0m %s\n' "$*"; }
run() { if $dry_run; then say "(dry-run) $*"; else "$@"; fi; }

backed_up=0
copied=0
while IFS= read -r -d '' file; do
    rel="${file#"$SRC"/}"
    target="$HOME/$rel"
    tmp="$(mktemp)"
    # Rutas absolutas que dependen del usuario.
    sed "s|@HOME@|$HOME|g" "$file" > "$tmp"
    if [[ -f "$target" ]] && cmp -s "$tmp" "$target"; then
        rm -f "$tmp"; continue
    fi
    if [[ -f "$target" ]]; then
        run mkdir -p "$(dirname "$BACKUP_DIR/$rel")"
        run cp -a "$target" "$BACKUP_DIR/$rel"
        backed_up=$((backed_up + 1))
    fi
    run mkdir -p "$(dirname "$target")"
    run install -m "$(stat -c %a "$file")" "$tmp" "$target"
    rm -f "$tmp"
    copied=$((copied + 1))
    say "instalado ~/$rel"
done < <(find "$SRC" -type f -print0 | sort -z)

# Host de mensajería nativa para la extensión de Gemini (Firefox/Zen).
host_json="$HOME/.mozilla/native-messaging-hosts/gemini_usage_bar.json"
host_content="{\"name\":\"gemini_usage_bar\",\"description\":\"Uso de Gemini para la barra\",\"path\":\"$HOME/.local/bin/gemini-usage-host\",\"type\":\"stdio\",\"allowed_extensions\":[\"gemini-usage-bar@local\"]}"
if [[ ! -f "$host_json" ]] || [[ "$(cat "$host_json")" != "$host_content" ]]; then
    run mkdir -p "$(dirname "$host_json")"
    if ! $dry_run; then printf '%s\n' "$host_content" > "$host_json"; fi
    say "instalado host nativo de Gemini"
fi

if [[ $copied -eq 0 ]]; then
    say "archivos personales al día"
elif [[ $backed_up -gt 0 ]]; then
    say "$backed_up archivo(s) anterior(es) respaldado(s) en $BACKUP_DIR"
fi

# Servicio de perfiles de energía (rendimiento con cargador, balanceado en batería).
if command -v systemctl >/dev/null 2>&1 && systemctl --user show-environment >/dev/null 2>&1; then
    run systemctl --user daemon-reload
    if ! systemctl --user is-enabled --quiet power-profile-auto.service 2>/dev/null; then
        if command -v powerprofilesctl >/dev/null 2>&1; then
            run systemctl --user enable --now power-profile-auto.service && say "power-profile-auto.service activado"
        else
            say "powerprofilesctl no está instalado: power-profile-auto.service queda sin activar"
        fi
    fi
fi

if $merge_config; then
    if [[ ! -f "$INIR_CONFIG" ]]; then
        say "no existe $INIR_CONFIG todavía; ejecuta 'personal/install.sh --config' después de iniciar iNiR"
    elif $dry_run; then
        say "(dry-run) fusionaría personal/inir-overrides.json en $INIR_CONFIG"
    else
        mkdir -p "$BACKUP_DIR"
        cp -a "$INIR_CONFIG" "$BACKUP_DIR/config.json"
        python3 -I - "$INIR_CONFIG" "$PERSONAL_DIR/inir-overrides.json" <<'PY'
import json, sys
from pathlib import Path
path, overrides_path = Path(sys.argv[1]), Path(sys.argv[2])
current = json.loads(path.read_text())
overrides = json.loads(overrides_path.read_text())
def merge(target, source):
    for key, value in source.items():
        if isinstance(value, dict):
            if not isinstance(target.get(key), dict):
                target[key] = {}
            merge(target[key], value)
        else:
            target[key] = value
merge(current, overrides)
tmp = path.with_suffix('.json.personal-tmp')
tmp.write_text(json.dumps(current, ensure_ascii=False, indent=4) + '\n')
tmp.replace(path)
PY
        say "ajustes personales fusionados en config.json (respaldo en $BACKUP_DIR)"
    fi
fi
