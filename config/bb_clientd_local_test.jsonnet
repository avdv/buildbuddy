local cacheDirectory = std.extVar('HOME') + '/.cache/bb_clientd_test';

{
  // Maximum supported Protobuf message size.
  maximumMessageSizeBytes: 16 * 1024 * 1024,
  maximumTreeSizeBytes: 256 * 1024 * 1024,

  // Local cache sizes
  casBlocksSizeBytes:: 10 * 1024 * 1024 * 1024,  # 10 GB
  filePoolSizeBytes:: 10 * 1024 * 1024 * 1024,   # 10 GB
  
  averageCasBlobSizeBytes:: 5 * 1024,
  casKeyLocationMapSizeBytes:: std.ceil((self.casBlocksSizeBytes * 66) / (self.averageCasBlobSizeBytes * 0.5)),
  
  acBlocksSizeBytes:: 1024 * 1024 * 1024,  # 1 GB
  averageAcBlobSizeBytes:: 1024,
  acKeyLocationMapSizeBytes:: std.ceil((self.acBlocksSizeBytes * 66) / (self.averageAcBlobSizeBytes * 0.5)),

  // Connect to local BuildBuddy server
  grpcClient:: {
    address: 'localhost:1985',
    addMetadata: [
      { header: 'x-buildbuddy-api-key', values: ['iqeZtfjvX1UDELsBYAYO'] },
    ],
    addMetadataJmespathExpression: {
      expression: |||
        {
          "build.bazel.remote.execution.v2.requestmetadata-bin": incomingGRPCMetadata."build.bazel.remote.execution.v2.requestmetadata-bin"
        }
      |||,
    },
    keepalive: {
      time: '60s',
      timeout: '30s',
    },
  },

  // Storage backends
  blobstore: {
    actionCache: { demultiplexing: { instanceNamePrefixes: {
      '': { backend: { grpc: { client: $.grpcClient } } },
    } } },
    contentAddressableStorage: { withLabels: {
      backend: { demultiplexing: { instanceNamePrefixes: {
        '': { backend: { readCaching: {
          slow: {
            existenceCaching: {
              backend: { label: 'remoteCAS' },
              existenceCache: {
                cacheSize: 1000 * 1000,
                cacheDuration: '300s',
                cacheReplacementPolicy: 'LEAST_RECENTLY_USED',
              },
            },
          },
          fast: { label: 'localCAS' },
          replicator: {
            deduplicating: {
              concurrencyLimiting: {
                base: { 'local': {} },
                maximumConcurrency: 100,
              },
            },
          },
        } } },
      } } },
      labels: {
        localCAS: { 'local': {
          keyLocationMapOnBlockDevice: { file: {
            path: cacheDirectory + '/cas/key_location_map',
            sizeBytes: $.casKeyLocationMapSizeBytes,
          } },
          keyLocationMapMaximumGetAttempts: 16,
          keyLocationMapMaximumPutAttempts: 64,
          oldBlocks: 1,
          currentBlocks: 5,
          newBlocks: 1,
          blocksOnBlockDevice: {
            source: { file: {
              path: cacheDirectory + '/cas/blocks',
              sizeBytes: $.casBlocksSizeBytes,
            } },
            spareBlocks: 1,
            dataIntegrityValidationCache: {
              cacheSize: 100000,
              cacheDuration: '14400s',
              cacheReplacementPolicy: 'LEAST_RECENTLY_USED',
            },
          },
          persistent: {
            stateDirectoryPath: cacheDirectory + '/cas/persistent_state',
            minimumEpochInterval: '300s',
          },
        } },
        remoteCAS: { grpc: { client: $.grpcClient } },
      },
    } },
  },

  // Schedulers (not used in this local test setup)
  schedulers: {},

  // gRPC server for Bazel to connect to
  grpcServers: [{
    listenPaths: [cacheDirectory + '/grpc'],
    authenticationPolicy: { allow: {} },
  }],

  // FUSE mount point
  mount: {
    mountPath: std.extVar('HOME') + '/bb_clientd',
    fuse: {
      directoryEntryValidity: '300s',
      inodeAttributeValidity: '300s',
      // Disabled: allow_other requires /etc/fuse.conf in the sandbox
      // allowOther: true,
    },
  },

  // File pool for scratch and outputs
  filePool: { blockDevice: { file: {
    path: cacheDirectory + '/filepool',
    sizeBytes: $.filePoolSizeBytes,
  } } },

  // Output path persistence
  outputPathPersistency: {
    stateDirectoryPath: cacheDirectory + '/outputs',
    maximumStateFileSizeBytes: 1024 * 1024 * 1024,
    maximumStateFileAge: '604800s',
  },

  // Directory cache
  directoryCache: {
    maximumCount: 10000,
    maximumSizeBytes: 1024 * self.maximumCount,
    cacheReplacementPolicy: 'LEAST_RECENTLY_USED',
  },

  // Retry settings
  maximumFileSystemRetryDelay: '300s',

  global: {
    logPaths: [cacheDirectory + '/log'],
    
    // Enable diagnostic HTTP server for debugging
    diagnosticsHttpServer: {
      httpServers: [{
        listenAddresses: ['127.0.0.1:9092'],
        authenticationPolicy: { allow: {} },
      }],
      enablePrometheus: true,
      enablePprof: true,
      enableActiveSpans: true,
    },
  },
}
