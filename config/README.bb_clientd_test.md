# Testing BuildBuddy with bb-clientd

This setup allows you to test remote builds with bb-clientd integration.

## Prerequisites

1. **Start Redis**:
```bash
# Using Docker
docker run -d --name buildbuddy-redis -p 6379:6379 redis:7-alpine

# Or install and start Redis directly
# Ubuntu/Debian: sudo apt install redis-server && sudo systemctl start redis
# macOS: brew install redis && brew services start redis
```

2. Create necessary directories:
```bash
mkdir -p ~/.cache/bb_clientd_test/{ac,cas,outputs}/{persistent_state,}
mkdir -p ~/bb_clientd
mkdir -p /tmp/buildbuddy_bb_clientd_test/{storage,cache,executor,executor_cache,executor_storage}
```

## Why Redis is Required

Redis is **required** for remote execution in BuildBuddy. It's used for:
- Task scheduling and queueing
- Executor registration and health tracking
- Real-time execution state coordination between server and executors

Without Redis, the scheduler server will fail to start with: "Redis is required for remote execution"

## Configuration Notes

### Executor Authentication (Optional)

With `enable_anonymous_usage: true` on the server, **API keys are NOT required** for local testing. The executor will connect anonymously.

If you want to test with API key authentication for production-like scenarios:

#### Create API key via UI

1. Visit http://localhost:8080 and create an organization
2. Go to Settings → API Keys → Create API Key
3. **Select "Read+Write key"** (includes `REGISTER_EXECUTOR` capability)
4. Copy the API key
5. Add to `config/executor.bb_clientd_test.yaml`:
   ```yaml
   executor:
     api_key: "YOUR_API_KEY_HERE"
   ```
6. Restart the executor

### Quick Start (using helper scripts)

```bash
# 0. Start Redis (required!)
docker run -d --name buildbuddy-redis -p 6379:6379 redis:7-alpine

# 1. Set up directories (one time only)
./config/setup_bb_clientd_test.sh

# 2. Start bb-clientd (in terminal 1)
./config/start_bb_clientd.sh

# 3. Start the server (in terminal 2)
./config/start_server.sh

# 4. Start the executor (in terminal 3)
./config/start_executor.sh

# Note: API keys are NOT required with enable_anonymous_usage: true
```

### Manual Start (detailed)

### 1. Start bb-clientd

In terminal 1:
```bash
cd bb-clientd
export HOME=$HOME
nix run github:malt3/bazel-env#bazel-full -- run //cmd/bb_clientd:bb_clientd -- \
  $(pwd)/configs/bb_clientd_local_test.jsonnet
```

Verify it's running:
```bash
ls -la ~/bb_clientd
# Should show: cas/, outputs/, scratch/
```

### 2. Start the enterprise server

In terminal 2:
```bash
nix run github:malt3/bazel-env#bazel-full -- run //enterprise/server/cmd/server:server -- \
  --config_file=config/buildbuddy.bb_clientd_test.yaml
```

The server will be available at http://localhost:8080

### 3. Start the executor

In terminal 3:
```bash
cd /path/to/buildbuddy_upstream  # Make sure you're in the repo root
./config/start_executor.sh
```

**Important:** The executor must be started from the repository root directory, as it needs to find the config file at the correct path.

## Running a remote build

Once all services are running, test with a simple build:

```bash
# Using bb-clientd as a proxy
bazel build //server/version:version \
  --remote_executor="unix://$HOME/.cache/bb_clientd_test/grpc" \
  --remote_instance_name="" \
  --remote_cache="unix://$HOME/.cache/bb_clientd_test/grpc"

# With Bazel Output Service (for lazy loading outputs)
bazel build //server/version:version \
  --remote_executor="unix://$HOME/.cache/bb_clientd_test/grpc" \
  --remote_instance_name="" \
  --experimental_remote_output_service="unix://$HOME/.cache/bb_clientd_test/grpc" \
  --experimental_remote_output_service_output_path_prefix="$HOME/bb_clientd/outputs"
```

## Testing bb-clientd mounts

You can verify bb-clientd is working by checking the FUSE mount:

```bash
# View CAS contents
ls ~/bb_clientd/cas/

# Access scratch space
ls ~/bb_clientd/scratch/

# View outputs (if using Bazel Output Service)
ls ~/bb_clientd/outputs/
```

## Cleanup

To stop all services and clean up:

```bash
# Stop Redis (if using Docker)
docker stop buildbuddy-redis && docker rm buildbuddy-redis

# Unmount bb-clientd (if needed)
umount ~/bb_clientd 2>/dev/null || fusermount -u ~/bb_clientd 2>/dev/null

# Remove test data
rm -rf ~/.cache/bb_clientd_test
rm -rf /tmp/buildbuddy_bb_clientd_test
rm -rf ~/bb_clientd
```

## Notes

- The executor is configured with `enable_bb_clientd: true` to use bb-clientd for tree mounts
- bb-clientd caches CAS objects locally to speed up repeated builds
- The mount point `~/bb_clientd` provides direct access to the CAS via FUSE
- All services use local storage and SQLite for testing
