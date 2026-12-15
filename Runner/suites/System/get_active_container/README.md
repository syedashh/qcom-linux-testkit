# get_active_container

Checks Docker container visibility across running, stopped, and auto-remove
states using uniquely named test containers.

## Parameters

- `DOCKER_TEST_IMAGE`: image used by the test; defaults to
  `busybox:latest`.
- `DOCKER_TEST_IMAGE_URL`: optional HTTP(S) URL for a Docker image archive. If
  the image is not already loaded, the suite downloads the archive, loads it,
  and verifies the configured image tag. The URL must be reachable from the DUT.
- `DOCKER_TEST_DOWNLOAD_TIMEOUT`: download deadline in seconds; defaults to
  `300`.
- `DOCKER_TEST_ALLOW_PULL`: set to `true` to explicitly allow a bounded
  registry pull when no archive URL is provided.

## Behavior

The suite verifies that a running container appears in `docker ps`, a stopped
container remains in `docker ps -a`, and a stopped container started with
`--rm` disappears. Cleanup removes any test-owned containers. Docker
operations, polling checks, and cleanup use finite deadlines.
