# iNiR — fork personal de VichoMatus

Fork de [snowarch/iNiR](https://github.com/snowarch/iNiR) **2.33.0** (commit `48cdcecb`) con mi configuración integrada. Se instala igual que iNiR y deja mi escritorio listo.

Equipo de referencia: CachyOS, Niri 26.04, ASUS Zenbook 14 UM3406GA.

## Instalar

```bash
git clone https://github.com/VichoMatus/iNiR.git
cd iNiR
./setup install
```

`./setup update` trae los cambios de este fork y vuelve a copiar la capa personal sin tocar `config.json`.

## Qué cambia respecto a iNiR

**Shell (QML, en sus rutas normales del repo)**

| Archivo | Cambio |
|---|---|
| `modules/bar/ClaudeUsage.qml`, `CodexUsage.qml`, `GeminiUsage.qml` | Widgets de uso de Claude, Codex y Gemini (Antigravity). Cada uno se oculta solo si esa cuenta no está en el equipo |
| `modules/bar/BarContent.qml`, `qmldir`, `modules/common/widgets/BarModuleOrderEditor.qml` | Registran esos widgets; se agregan o quitan desde **Ajustes → Barra** |
| `modules/bar/ClockWidget.qml` | Clic en el reloj abre un calendario |
| `modules/bar/Resources.qml` | RAM en GB, CPU %, temperatura (sensor amdgpu si no hay k10temp) |
| `modules/bar/TurboMedia.qml`, `TurboLyrics.qml`, `TurboBackdrop.qml`, `UsageBars.qml` (nuevos) | Modo turbo (perfil de energía Performance): fondo con los colores de la carátula, canción y letra animada en la barra, rendimiento en un icono con popup y uso de IA en barras |
| `modules/bar/BarText.qml` (nuevo) | Tipografía propia de la barra: `bar.fontFamily` (vacío = la del sistema) |
| `modules/common/widgets/BarIsland.qml` (nuevo) | Isla que sale del centro de la barra con animación propia, estilo notch |
| `modules/onScreenDisplay/`, `modules/notificationPopup/NotificationPopup.qml` | Volumen, brillo y notificaciones salen en la isla (`osd.style: "island"`, `notifications.position: "topCenter"`); si la barra no está fija, desde el borde superior |
| `modules/common/Config.qml`, `modules/settings/ToolsConfig.qml`, `InterfaceConfig.qml` | Opciones nuevas en Ajustes: "Salir desde la barra" y anclaje "Desde la barra" |

**Niri** — `defaults/niri/`: mi configuración (pantallas, gaps, binds, tecla Copilot, animaciones). Se instala en la primera instalación; en actualizaciones iNiR conserva la existente.

**Capa personal** — `personal/`:

- `home/`: se copia a `~/` — `modo-tele`, `power-profile-auto` (+ servicio systemd), `bar-copilot-toggle`, `claude-usage`, `codex-usage`, `gemini-usage`, lanzador de Modo Tele y autostart oculto de Blueman/LocalSearch.
- `inir-overrides.json`: ajustes que se fusionan en `~/.config/inir/config.json` (layout de barra, energía, inactividad, límite de carga, widgets, sin aviso de música).
- `install.sh`: lo ejecutan `./setup install` y `./setup update`. Respalda en `~/.local/state/inir-personal-backups/` cualquier archivo que vaya a sobrescribir.

```bash
personal/install.sh --dry-run   # ver qué cambiaría
personal/install.sh             # copiar archivos (no toca config.json)
personal/install.sh --config    # además aplicar inir-overrides.json
```

### Aplicaciones

En la primera instalación (`./setup install`), al final aparece un menú para elegir qué instalar. También se puede abrir cuando quieras:

```bash
personal/apps.sh            # menú
personal/apps.sh --list     # qué hay y qué ya está instalado
personal/apps.sh claude codex agy   # instalar por id
```

| App | Cómo se instala |
|---|---|
| Claude Code, Codex CLI, Antigravity CLI (`agy`) | Instalador oficial de cada uno, en `~/.local` (sin sudo) |
| Gemini CLI | `npm` en `~/.local` (requiere nodejs) |
| Claude Desktop, T3 Code, Antigravity, Codex app, Zen, Vesktop, GitHub CLI, Docker | Paquetes de CachyOS/Arch o AUR con `paru`/`yay` |

Docker queda activo **bajo demanda** (`docker.socket`): el daemon solo arranca cuando algo lo usa.
Zen: `personal/install.sh` activa la descarga de pestañas inactivas en cada perfil existente; si recién lo instalaste, ábrelo una vez y vuelve a correr `personal/install.sh`.

### Conectar Claude, Codex o Gemini

| Widget | Qué necesita | Cómo se lee |
|---|---|---|
| Claude | Haber iniciado sesión en Claude Code (`~/.claude/.credentials.json`) | API de uso de Anthropic con tu sesión; el token nunca se imprime |
| Codex | Haber usado Codex CLI al menos una vez | Último límite guardado en `~/.codex/sessions`; sin red |
| Gemini (Antigravity) | `agy` instalado | `agy -p /usage` |

## Instalar en otro PC

Funciona en cualquier Arch (o derivado) con Niri: `git clone` + `./setup install`. Lo que depende del equipo se separa así:

- **Pantallas**: no van en la config general; Niri detecta resolución y escala solas. Lo propio de cada equipo va en `~/.config/niri/config.d/95-equipo.kdl` (ver `niri msg outputs`).
- **Teclado e idioma**: en la primera instalación se usan los del sistema (`localectl`, `/etc/locale.conf`) en vez de mi `latam` / `es_AR`.
- **Mi Zenbook** (`personal/machines/zenbook-um3406/`): pantallas y límite de carga al 60 %. Solo se aplica si el modelo coincide.
- **Fn+←/→ cambian de canción en todos los equipos** (pensado para laptops ASUS, que envían Inicio/Fin con esas teclas).

Para agregar otro equipo: crear `personal/machines/<nombre>/` con `match` (texto del modelo, `cat /sys/class/dmi/id/product_name`), `niri.kdl` y, si hace falta, `inir-overrides.json`.

## Traer cambios de iNiR original

```bash
git fetch upstream
git merge upstream/main     # o una etiqueta: git merge v3.2.0
```

Los conflictos aparecerán solo en los archivos de la tabla de arriba, `defaults/niri/`, `setup` y `sdata/subcmd-install/3.files.sh` (dos ganchos pequeños que llaman a `personal/install.sh`).

## Créditos

- **[iNiR](https://github.com/snowarch/iNiR)** — snowarch y colaboradores. Es la base completa de este repositorio; el historial original se conserva en git.
- iNiR a su vez se basa en *illogical-impulse* de end-4 y usa [Quickshell](https://quickshell.org) y [Niri](https://github.com/YaLTeR/niri).

## Licencia

GPL-3.0, igual que iNiR. Ver `LICENSE` y `NOTICE`.
