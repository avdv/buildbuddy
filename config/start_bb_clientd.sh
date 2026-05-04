#!/usr/bin/env bash
# Start bb-clientd daemon for testing

set -e

cd "$(dirname "$0")/../bb-clientd"

echo "Starting bb-clientd..."
echo "Mount point: ~/bb_clientd"
echo "Cache directory: ~/.cache/bb_clientd_test"
echo ""

# Ensure mount point is clean
if mountpoint -q ~/bb_clientd 2>/dev/null; then
    echo "Unmounting existing bb_clientd mount..."
    umount ~/bb_clientd 2>/dev/null || fusermount -u ~/bb_clientd 2>/dev/null || true
fi

export HOME=$HOME

nix run github:malt3/bazel-env#bazel-full -- --nohome_rc run //cmd/bb_clientd:bb_clientd -- \
  $(pwd)/configs/bb_clientd_local_test.jsonnet
