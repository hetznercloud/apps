#!/bin/bash
#
# Boot test for the OpenPeeps app image. Spun from the snapshot on a test
# server: first boot generates secrets (001_onboot), then this drives the
# first-login setup non-interactively and checks the app answers.
#
# NOTE: requires code.openpeeps.org/openpeeps/openpeeps to be pullable
# (anonymously via the token flow). See README.md → "Image Source".
set -uexo pipefail

export DEBIAN_FRONTEND=noninteractive

apt-get update
apt-get install -y expect

# Drive the first-boot setup: standalone mode (empty domain), confirm.
expect <<"EXPECT"
set timeout -1
spawn /opt/hcloud/openpeeps_setup.sh
expect -exact "Domain for federation \[leave empty for standalone HTTP\]: "
send -- "\r"
expect -exact "Start OpenPeeps with these settings? \[Y/n\] "
send -- "Y\r"
expect eof
EXPECT

# The stack pulls images and migrates the schema on first start; wait for it.
for _ in $(seq 1 60); do
  if curl -fsS localhost >/dev/null 2>&1; then
    echo "OpenPeeps responded on http://localhost."
    exit 0
  fi
  sleep 5
done

echo "OpenPeeps did not respond within 5 minutes." >&2
exit 1
