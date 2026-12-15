# run_container

Runs a foreground Alpine container and checks its output, then starts a
detached Alpine container and verifies that Docker lists it as running.

## Parameters

- `DOCKER_TEST_IMAGE`: image used for the test; defaults to `alpine:latest`.
- `DOCKER_TEST_IMAGE_URL`: optional HTTP(S) URL for a Docker image archive. If
  the image is not already loaded, the suite downloads the archive, loads it,
  and verifies the configured image tag. The URL must be reachable from the DUT.
- `DOCKER_TEST_DOWNLOAD_TIMEOUT`: download deadline in seconds; defaults to
  `300`.
- `DOCKER_TEST_ALLOW_PULL`: set to `true` to explicitly allow a bounded
  registry pull when no archive URL is provided.

The foreground container is named so TestKit cleanup can remove it if a command
times out. The detached container is also removed during finalization. Docker
operations and cleanup use finite deadlines.
