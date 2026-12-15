# kill_container

Starts an Alpine container that stays running, kills it, then checks its state
and visibility in `docker ps -a`.

## Parameters

- `DOCKER_TEST_IMAGE`: image used for the test; defaults to
  `alpine:latest`.
- `DOCKER_TEST_IMAGE_URL`: optional HTTP(S) URL for a Docker image archive. If
  the image is not already loaded, the suite downloads the archive, loads it,
  and verifies the configured image tag. The URL must be reachable from the DUT.
- `DOCKER_TEST_DOWNLOAD_TIMEOUT`: download deadline in seconds; defaults to
  `300`.
- `DOCKER_TEST_ALLOW_PULL`: set to `true` to explicitly allow a bounded
  registry pull when no archive URL is provided.

## Behavior

The test container receives a unique name. All Docker operations, including
cleanup, use the shared bounded-timeout helper. TestKit finalization removes
the owned container and fails the result if cleanup cannot complete.
