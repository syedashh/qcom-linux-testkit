# diff_container

Verifies that `docker diff` reports `/log.txt` after a test container creates
it in the writable layer.

## Parameters

- `DOCKER_TEST_IMAGE`: image used for the container; defaults to
  `alpine:latest`.
- `DOCKER_TEST_IMAGE_URL`: optional HTTP(S) URL for a Docker image archive. If
  the image is not already loaded, the suite downloads the archive, loads it,
  and verifies the configured image tag. The URL must be reachable from the DUT.
- `DOCKER_TEST_DOWNLOAD_TIMEOUT`: download deadline in seconds; defaults to
  `300`.
- `DOCKER_TEST_ALLOW_PULL`: set to `true` to explicitly allow a bounded
  registry pull when no archive URL is provided.

## Behavior

The suite starts a uniquely named detached container, checks for an added-file
entry, and removes the container during TestKit finalization. Every Docker
command, including an explicitly enabled image pull and cleanup, has a finite
deadline. Command logs and the final LAVA result are retained in this directory.
