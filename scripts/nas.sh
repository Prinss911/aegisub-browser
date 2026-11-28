#!/bin/bash
# Deterministic SSH wrapper to the deploy-target NAS (used by workflow spikes).
# Credentials come from the gitignored .nas.env; never echo them.
set -eu
cd "$(dirname "$0")/.."
. ./.nas.env
export SSH_ASKPASS="$PWD/.nas-askpass.sh"
export SSH_ASKPASS_REQUIRE=force
export DISPLAY=:0
exec ssh -o StrictHostKeyChecking=accept-new -o ConnectTimeout=10 "$NAS_USER@$NAS_ADDR" "$@"
