#!/usr/bin/env bash
# harden-ssh.sh
#
# Configures private-key SSH authentication on a lab server (web-01, web-02,
# or lb-01) and disables password authentication.
#
# Usage (from your host machine, once the containers are up):
#   ./scripts/harden-ssh.sh <ssh-port>
#
# Example (matches web_infra_lab's docker-compose port mapping):
#   ./scripts/harden-ssh.sh 2211   # web-01
#   ./scripts/harden-ssh.sh 2212   # web-02
#   ./scripts/harden-ssh.sh 2210   # lb-01
#
# Prerequisites:
#   - The container is running and reachable at localhost:<port>
#   - You can still log in with the ubuntu/pass123 password (this script
#     disables that at the very end, so run it once per server and verify
#     key login works BEFORE moving to the next server).

set -euo pipefail

PORT="${1:?Usage: $0 <ssh-port>}"
HOST="localhost"
USER="ubuntu"
KEY_PATH="$HOME/.ssh/web_infra_lab_key"

# 1. Generate a single key pair to reuse across all three servers
#    (skip if it already exists so re-running this script is safe)
if [ ! -f "$KEY_PATH" ]; then
    echo ">> Generating ed25519 key pair at $KEY_PATH"
    ssh-keygen -t ed25519 -f "$KEY_PATH" -N "" -C "web-infra-lab"
else
    echo ">> Reusing existing key pair at $KEY_PATH"
fi

# 2. Copy the public key to the server (will prompt for pass123 once)
echo ">> Copying public key to $USER@$HOST:$PORT"
ssh-copy-id -i "${KEY_PATH}.pub" -p "$PORT" "$USER@$HOST"

# 3. Confirm key-based login works before touching password auth
echo ">> Verifying key-based login..."
ssh -i "$KEY_PATH" -p "$PORT" -o PasswordAuthentication=no "$USER@$HOST" \
    "echo OK: logged in as \$(whoami) via public key"

# 4. Disable password authentication on the server
echo ">> Disabling password authentication on $USER@$HOST:$PORT"
ssh -i "$KEY_PATH" -p "$PORT" "$USER@$HOST" bash -s <<'REMOTE'
set -e
sudo sed -i \
  -e 's/^#\?PasswordAuthentication.*/PasswordAuthentication no/' \
  -e 's/^#\?ChallengeResponseAuthentication.*/ChallengeResponseAuthentication no/' \
  -e 's/^#\?KbdInteractiveAuthentication.*/KbdInteractiveAuthentication no/' \
  /etc/ssh/sshd_config
sudo systemctl restart ssh || sudo service ssh restart
REMOTE

echo ">> Done. Re-verifying that key login still works and password login is now rejected..."
ssh -i "$KEY_PATH" -p "$PORT" "$USER@$HOST" "echo key login still OK"
if ssh -p "$PORT" -o PasswordAuthentication=yes -o PubkeyAuthentication=no \
     -o BatchMode=yes "$USER@$HOST" true 2>/dev/null; then
    echo "!! WARNING: password auth still appears to work, check sshd_config"
else
    echo ">> Confirmed: password authentication is disabled on this server."
fi
