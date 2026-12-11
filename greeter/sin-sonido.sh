#!/bin/sh
# La pantalla de login (usuario greeter) no necesita sonido: si arranca PipeWire, al cerrar sesión
# se queda con el Bluetooth y tus auriculares se desconectan. Esto impide que lo arranque
# (solo para el usuario greeter; los demás usuarios no cambian). Ejecutar con sudo.
set -e
for u in pipewire.socket pipewire.service pipewire-pulse.socket pipewire-pulse.service wireplumber.service; do
    mkdir -p "/etc/systemd/user/$u.d"
    printf '[Unit]\n# sin sonido en la pantalla de login (dotfiles/greeter/sin-sonido.sh)\nConditionUser=!greeter\n' \
        > "/etc/systemd/user/$u.d/no-greeter.conf"
done
echo "Listo: la pantalla de login ya no arranca PipeWire."
