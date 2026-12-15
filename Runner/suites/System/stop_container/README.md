# stop_container

Starts a uniquely named BusyBox container, stops it, and verifies that it leaves
`docker ps` but remains in `docker ps -a` with the `exited` state.

## Parameters

- `DOCKER_TEST_IMAGE`: image used for the test; defaults to
  `busybox:latest`.
- `DOCKER_TEST_IMAGE_URL`: optional HTTP(S) URL for a Docker image archive. If
  the image is not already loaded, the suite downloads the archive, loads it,
  and verifies the configured image tag. The URL must be reachable from the DUT.
- `DOCKER_TEST_DOWNLOAD_TIMEOUT`: download deadline in seconds; defaults to
  `300`.
- `DOCKER_TEST_ALLOW_PULL`: set to `true` to explicitly allow a bounded
  registry pull when no archive URL is provided.

Test-owned state is removed through TestKit finalization. Every Docker
operation and cleanup command uses a finite deadline.
