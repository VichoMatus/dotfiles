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
#   personal/install.sh --apps     además ofrece instalar las aplicaciones (personal/apps.sh)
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
offer_apps=false
# En la primera instalación interactiva se ofrece el menú de aplicaciones.
[[ "${INSTALL_FIRSTRUN:-false}" == true && "${INIR_ASK:-true}" == true ]] && offer_apps=true
# En la primera instalación de iNiR se aplican los ajustes personales.
[[ "${INSTALL_FIRSTRUN:-false}" == true ]] && merge_config=true
for arg in "$@"; do
    case "$arg" in
        --config) merge_config=true ;;
        --no-config) merge_config=false ;;
        --dry-run) dry_run=true ;;
        --apps) offer_apps=true ;;
        -h|--help) sed -n '2,17p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; exit 0 ;;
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

# Zen: descargar pestañas inactivas cuando la RAM se acaba (en cada perfil ya creado).
# Va fuera del bloque de colores que iNiR reescribe en user.js.
for profile in "$HOME"/.config/zen/*/ "$HOME"/.zen/*/; do
    [[ -f "${profile}prefs.js" ]] || continue
    user_js="${profile}user.js"
    grep -qsF '// Personal: ahorro de RAM' "$user_js" && continue
    if ! $dry_run; then
        tmp="$(mktemp)"
        cat > "$tmp" <<'ZEN'
// Personal: ahorro de RAM (pestañas inactivas se descargan si la memoria se acaba)
user_pref("browser.tabs.unloadOnLowMemory", true);
user_pref("browser.tabs.min_inactive_duration_before_unload", 300000);
user_pref("browser.sessionstore.restore_on_demand", true);
// Personal: fin
ZEN
        [[ -f "$user_js" ]] && cat "$user_js" >> "$tmp"
        install -m 644 "$tmp" "$user_js"; rm -f "$tmp"
    fi
    say "Zen: ahorro de RAM activado en ${profile%/} (reinicia Zen)"
done

# ── Este equipo y este sistema ─────────────────────────────────────────────
# Ajustes de un modelo concreto (pantallas, teclas del firmware, batería) viven en
# personal/machines/<equipo>/ y solo se aplican si el equipo coincide.
machine_dir=""
product="$(cat "${DMI_PRODUCT_FILE:-/sys/class/dmi/id/product_name}" 2>/dev/null || true)"
for d in "$PERSONAL_DIR"/machines/*/; do
    pattern="$(head -n1 "${d}match" 2>/dev/null || true)"
    if [[ -n "$pattern" && "$product" == *"$pattern"* ]]; then
        machine_dir="${d%/}"
        say "equipo reconocido: $product ($(basename "$machine_dir"))"
        break
    fi
done

NIRI_DIR="${XDG_CONFIG_HOME}/niri"
first_setup=false
{ [[ "${INSTALL_FIRSTRUN:-false}" == true ]] || $merge_config; } && first_setup=true

if $first_setup && [[ -d "$NIRI_DIR/config.d" ]]; then
    # Pantallas y teclas del equipo: solo si 95-equipo.kdl sigue siendo el vacío de fábrica.
    equipo_kdl="$NIRI_DIR/config.d/95-equipo.kdl"
    if [[ -n "$machine_dir" && -f "$machine_dir/niri.kdl" ]] \
        && ! grep -qsE '^[[:space:]]*(output|binds)' "$equipo_kdl"; then
        run install -m 644 "$machine_dir/niri.kdl" "$equipo_kdl"
        say "Niri: pantallas y teclas de este equipo instaladas"
    fi
fi

if [[ "${INSTALL_FIRSTRUN:-false}" == true ]] && ! $dry_run && [[ -d "$NIRI_DIR/config.d" ]]; then
    # Teclado: usar la distribución que ya tiene el sistema (mi config trae "latam").
    input_kdl="$NIRI_DIR/config.d/10-input-and-cursor.kdl"
    kb="$(localectl status 2>/dev/null | sed -n 's/.*X11 Layout: *//p' | head -n1)"
    if [[ "$kb" =~ ^[a-z0-9,_()-]+$ && "$kb" != latam && -f "$input_kdl" ]]; then
        sed -i -E "s/^([[:space:]]*)layout \"latam\"/\1layout \"$kb\"/" "$input_kdl"
        say "Niri: distribución de teclado del sistema ($kb)"
    fi
    # Idioma: usar el del sistema (mi config trae es_AR).
    env_kdl="$NIRI_DIR/config.d/40-environment.kdl"
    sys_lang="$(sed -n 's/^LANG=//p' "${LOCALE_CONF:-/etc/locale.conf}" 2>/dev/null | tr -d '"' | head -n1)"
    if [[ "$sys_lang" =~ ^[A-Za-z_]+(\.[A-Za-z0-9-]+)?$ && "$sys_lang" != es_AR.UTF-8 && -f "$env_kdl" ]]; then
        sed -i -e "s/\"es_AR\.UTF-8\"/\"$sys_lang\"/g" -e "s/\"es_AR:es_419:es\"/\"${sys_lang%%.*}\"/" "$env_kdl"
        say "Niri: idioma del sistema ($sys_lang)"
    fi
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
        override_files=("$PERSONAL_DIR/inir-overrides.json")
        [[ -n "$machine_dir" && -f "$machine_dir/inir-overrides.json" ]] && override_files+=("$machine_dir/inir-overrides.json")
        python3 -I - "$INIR_CONFIG" "${override_files[@]}" <<'PY'
import json, sys
from pathlib import Path
path = Path(sys.argv[1])
current = json.loads(path.read_text())
def merge(target, source):
    for key, value in source.items():
        if isinstance(value, dict):
            if not isinstance(target.get(key), dict):
                target[key] = {}
            merge(target[key], value)
        else:
            target[key] = value
for overrides_path in sys.argv[2:]:   # generales primero, luego los del equipo
    merge(current, json.loads(Path(overrides_path).read_text()))
tmp = path.with_suffix('.json.personal-tmp')
tmp.write_text(json.dumps(current, ensure_ascii=False, indent=4) + '\n')
tmp.replace(path)
PY
        say "ajustes personales fusionados en config.json (respaldo en $BACKUP_DIR)"
    fi
fi

# Aplicaciones (Claude Code, Codex, Antigravity, T3 Code, Zen...): solo con terminal interactiva.
if $offer_apps && ! $dry_run; then
    if [[ -t 0 && -t 1 ]]; then
        "$PERSONAL_DIR/apps.sh" || say "algunas aplicaciones no se instalaron; reintenta con personal/apps.sh"
    else
        say "para instalar las aplicaciones: personal/apps.sh"
    fi
fi
