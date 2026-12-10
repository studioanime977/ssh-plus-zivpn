#!/bin/bash
apt-get install -y python3 python3-flask figlet || exit 1
install -D -m 0755 /etc/SSHPlus/checkuser.py /usr/lib/checkuser/checkuser.py || exit 1
printf '%s\n' 'CheckUser está disponible desde el menú.'
