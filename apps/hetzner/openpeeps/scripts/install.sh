#!/bin/sh
# Install Docker Engine + the compose plugin (get.docker.com ships both).
set -e

curl -fsSL https://get.docker.com -o /tmp/get-docker.sh
sh /tmp/get-docker.sh
rm -f /tmp/get-docker.sh

# Sanity check: compose plugin must be available for the stack.
docker compose version
