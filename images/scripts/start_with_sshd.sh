#!/bin/sh
# Inject sshd start before container entrypoint
#
# Requires 'openssh-server' package
#
# Ensure /etc/ssh/sshd_config in the container exists, see images/config/sshd_config

set -e

SSH_DIR="$HOME/.ssh"
KEY_DIR="$SSH_DIR/host_keys"

mkdir -p "$KEY_DIR"
chmod 700 "$SSH_DIR" "$KEY_DIR"
# Generate host ket in persistent volume so ssh connections recognize the server
if [ ! -f "$KEY_DIR/ssh_host_ed25519_key" ]; then
  ssh-keygen -q -t ed25519 -N '' -f "$KEY_DIR/ssh_host_ed25519_key"
fi

# SSH sessions don't inherit the container's environment, so write it out.
# Note: this puts your API keys in a 600 file in the home volume.
env | grep -Ev '^(HOSTNAME|HOME|PWD|SHLVL|TERM|_)=' > "$SSH_DIR/environment"
chmod 600 "$SSH_DIR/environment"

[ -f "$SSH_DIR/authorized_keys" ] && chmod 600 "$SSH_DIR/authorized_keys"

# Daemonizes itself; logs go to /tmp/sshd.log
/usr/sbin/sshd -f /etc/ssh/sshd_config -E /tmp/sshd.log

exec "$@"
