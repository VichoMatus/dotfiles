# Audio USB — Razer BlackShark V2 Pro

Problema: con el control por hardware, el volumen solo se notaba entre 0 y ~10 %;
por encima sonaba igual.

Solución (13 dic 2026): `~/.config/wireplumber/wireplumber.conf.d/51-razer-blackshark-volume.conf`
activa `api.alsa.soft-mixer = true` solo para este receptor. PipeWire baja el volumen
por software y el mezclador físico `PCM` queda fijo en 175/175 (0 dB) y activado.

El intento del 31 oct falló porque el `PCM` físico quedó silenciado (lo había
silenciado un script de prueba) y con soft-mixer PipeWire ya no lo toca. Si vuelve
a pasar, sin sonido:

    amixer -c R24 sset PCM 175 unmute

El valor del mezclador físico se guarda al apagar (`/var/lib/alsa/asound.state`) y
se restaura al conectar el receptor.

Revertir: borrar la regla, `systemctl --user restart wireplumber`.
