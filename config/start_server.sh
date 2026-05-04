#!/bin/bash
# Start BuildBuddy enterprise server for testing

set -e

cd "$(dirname "$0")/.."

# Check if Redis is running
if ! nc -z localhost 6379 2>/dev/null; then
    echo "ERROR: Redis is not running on localhost:6379"
    echo "Redis is REQUIRED for remote execution."
    echo ""
    echo "Start Redis with:"
    echo "  docker run -d --name buildbuddy-redis -p 6379:6379 redis:7-alpine"
    echo ""
    echo "Or if Redis is running elsewhere, update default_redis_target in:"
    echo "  config/buildbuddy.bb_clientd_test.yaml"
    exit 1
fi

echo "Starting BuildBuddy enterprise server..."
echo "UI will be available at: http://localhost:8080"
echo "gRPC port: 1985"
echo "Executor registration port: 1987"
echo "Redis: localhost:6379"
echo "Config file: $(pwd)/config/buildbuddy.bb_clientd_test.yaml"
echo ""

nix run github:malt3/bazel-env#bazel-full -- run //enterprise/server/cmd/server:server -- \
  --config_file=$(pwd)/config/buildbuddy.bb_clientd_test.yaml
