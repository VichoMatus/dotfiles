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
| `modules/bar/ClaudeUsage.qml`, `GeminiUsage.qml`, `GeminiAppUsage.qml` | Widgets de uso de Claude y Gemini en la barra |
| `modules/bar/BarContent.qml`, `qmldir` | Registran esos widgets (`claudeUsage`, `geminiUsage`, `geminiAppUsage`) |
| `modules/bar/ClockWidget.qml` | Clic en el reloj abre un calendario |
| `modules/bar/Resources.qml` | RAM en GB, CPU %, temperatura (sensor amdgpu si no hay k10temp) |
| `modules/notch/` | Notch tipo macOS: media, volumen, brillo, notificaciones, batería |
| `GlobalStates.qml`, `modules/onScreenDisplay/OnScreenDisplay.qml` | Volumen y brillo se envían al notch |
| `modules/ii/ShellIiPanelsImpl.qml` | Con la barra clásica, las notificaciones las muestra el notch |

**Niri** — `defaults/niri/`: mi configuración (pantallas, gaps, binds, tecla Copilot, animaciones). Se instala en la primera instalación; en actualizaciones iNiR conserva la existente.

**Capa personal** — `personal/`:

- `home/`: se copia a `~/` — `modo-tele`, `power-profile-auto` (+ servicio systemd), `bar-copilot-toggle`, `claude-usage`, `gemini-usage`, `gemini-usage-host`, lanzador de Modo Tele, autostart oculto de Blueman/LocalSearch, extensión de Gemini y pruebas del notch.
- `inir-overrides.json`: ajustes que se fusionan en `~/.config/inir/config.json` (layout de barra, energía, inactividad, límite de carga, widgets).
- `install.sh`: lo ejecutan `./setup install` y `./setup update`. Respalda en `~/.local/state/inir-personal-backups/` cualquier archivo que vaya a sobrescribir.

```bash
personal/install.sh --dry-run   # ver qué cambiaría
personal/install.sh             # copiar archivos (no toca config.json)
personal/install.sh --config    # además aplicar inir-overrides.json
```

La extensión de Gemini (`~/.local/share/gemini-usage-ext/gemini-usage-bar.xpi`) se instala a mano en Firefox/Zen.

## Traer cambios de iNiR original

```bash
git fetch upstream
git merge upstream/main     # o una etiqueta: git merge v3.2.0
```

Los conflictos aparecerán solo en los archivos de la tabla de arriba, `defaults/niri/`, `setup` y `sdata/subcmd-install/3.files.sh` (dos ganchos pequeños que llaman a `personal/install.sh`).

## Licencia

GPL-3.0, igual que iNiR. Ver `LICENSE` y `NOTICE`.
