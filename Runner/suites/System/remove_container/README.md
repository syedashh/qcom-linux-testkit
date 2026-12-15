# remove_container

Creates a uniquely named stopped container, confirms it is listed, removes it
with `docker rm`, and verifies it is absent from `docker ps -a`.

## Parameters

- `DOCKER_TEST_IMAGE`: image used to create the container; defaults to
  `busybox:latest`.
- `DOCKER_TEST_IMAGE_URL`: optional HTTP(S) URL for a Docker image archive. If
  the image is not already loaded, the suite downloads the archive, loads it,
  and verifies the configured image tag. The URL must be reachable from the DUT.
- `DOCKER_TEST_DOWNLOAD_TIMEOUT`: download deadline in seconds; defaults to
  `300`.
- `DOCKER_TEST_ALLOW_PULL`: set to `true` to explicitly allow a bounded
  registry pull when no archive URL is provided.

The test-owned container is removed by TestKit cleanup on early failures.
All Docker operations, including cleanup, use bounded deadlines.
