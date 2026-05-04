#!/usr/bin/env bash
# Helper script to set up directories for bb-clientd testing

set -e

echo "Setting up directories for bb-clientd test environment..."

# bb-clientd cache directories
mkdir -p ~/.cache/bb_clientd_test/ac/{persistent_state,}
mkdir -p ~/.cache/bb_clientd_test/cas/{persistent_state,}
mkdir -p ~/.cache/bb_clientd_test/outputs

# bb-clientd mount point
mkdir -p ~/bb_clientd

# BuildBuddy server directories
mkdir -p /tmp/buildbuddy_bb_clientd_test/{storage,cache}

# Executor directories
mkdir -p /tmp/buildbuddy_bb_clientd_test/executor
mkdir -p /tmp/buildbuddy_bb_clientd_test/executor_cache
mkdir -p /tmp/buildbuddy_bb_clientd_test/executor_storage

echo "✓ All directories created successfully!"
echo ""
echo "IMPORTANT: Redis is required for remote execution."
echo "IMPORTANT: Executors require an API key to register."
echo ""
echo "Next steps:"
echo "1. Start Redis:            docker run -d --name buildbuddy-redis -p 6379:6379 redis:7-alpine"
echo "2. Start bb-clientd:       ./config/start_bb_clientd.sh"
echo "3. Start server:           ./config/start_server.sh"
echo "4. Start executor:         ./config/start_executor.sh"
echo ""
echo "Note: API keys are NOT required with enable_anonymous_usage: true"

