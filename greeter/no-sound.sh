#!/bin/sh
# The login screen (greeter user) doesn't need sound: if it starts PipeWire, it takes over
# Bluetooth when you log out and your headphones disconnect. This stops it from starting it
# (only for the greeter user; other users don't change). Run with sudo.
set -e
for u in pipewire.socket pipewire.service pipewire-pulse.socket pipewire-pulse.service wireplumber.service; do
    mkdir -p "/etc/systemd/user/$u.d"
    printf '[Unit]\n# no sound on the login screen (dotfiles/greeter/no-sound.sh)\nConditionUser=!greeter\n' \
        > "/etc/systemd/user/$u.d/no-greeter.conf"
done
echo "Done: the login screen no longer starts PipeWire."
