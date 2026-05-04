#!/usr/bin/env bash
# Start BuildBuddy executor with bb-clientd support

set -e

cd "$(dirname "$0")/.."

echo "Starting BuildBuddy executor with bb-clientd support..."
echo "Connecting to server: localhost:1985"
echo "bb-clientd mount: ~/bb_clientd"
echo "Config file: $(pwd)/config/executor.bb_clientd_test.yaml"
echo ""

# Check if config file exists
if [ ! -f "config/executor.bb_clientd_test.yaml" ]; then
    echo "ERROR: Config file not found: $(pwd)/config/executor.bb_clientd_test.yaml"
    exit 1
fi

# Expand HOME variable in config
export HOME=$HOME

nix run github:malt3/bazel-env#bazel-full -- --nohome_rc run //enterprise/server/cmd/executor:executor -- \
  --config_file=$(pwd)/config/executor.bb_clientd_test.yaml
