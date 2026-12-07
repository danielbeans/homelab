#!/bin/sh
# Inject sshd start before container entrypoint
#
# Currently only supports Ubuntu/Debian image base
# Requires 'openssh-server' package
# Ensure /etc/ssh/sshd_config in the container exists, see images/config/sshd_config

set -e

# Match the user's UID/GID to PUID/PGID from compose 
#  -o allows reusing an ID the base image already assigned
PUID="${PUID:-911}"
PGID="${PGID:-911}"
if [ "$(id -g "$RUN_AS")" != "$PGID" ]; then
  groupmod -o -g "$PGID" "$RUN_AS"
fi
if [ "$(id -u "$RUN_AS")" != "$PUID" ]; then
  usermod -o -u "$PUID" "$RUN_AS"
fi
USER_HOME="$(getent passwd "$RUN_AS" | cut -d: -f6)"
chown "$PUID:$PGID" "$USER_HOME"   # top level only; the volume's contents are already owned

SSH_DIR="$HOME/.ssh"
KEY_DIR="$SSH_DIR/host_keys"

mkdir -p "$KEY_DIR"
chmod 700 "$SSH_DIR" "$KEY_DIR"
# Generate host ket in persistent volume so ssh connections recognize the server
if [ ! -f "$KEY_DIR/ssh_host_ed25519_key" ]; then
  ssh-keygen -q -t ed25519 -N '' -f "$KEY_DIR/ssh_host_ed25519_key"
fi

# SSH sessions don't inherit the container's environment; PAM reads this file
env | grep -Ev '^(HOSTNAME|HOME|PWD|SHLVL|TERM|USER|_)=' > /etc/environment
chmod 600 /etc/environment

# Daemonizes itself
/usr/sbin/sshd -E /var/log/sshd.log

# Drop privileges and hand off to Docker container's normal startup
export HOME="$USER_HOME" USER="$RUN_AS"
exec setpriv --reuid="$RUN_AS" --regid="$RUN_AS" --init-groups "$@"
