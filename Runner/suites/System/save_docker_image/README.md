# save_docker_image

Uses a local source image, creates a unique temporary image tag, saves
it to a tar archive, removes the temporary tag, reloads the archive, and runs a
container from the restored image.

## Parameters

- `DOCKER_TEST_IMAGE`: source image; defaults to `busybox:latest`. The image
  must be loaded locally or provided through `DOCKER_TEST_IMAGE_URL`.
- `DOCKER_TEST_IMAGE_URL`: optional HTTP(S) URL for a Docker image archive. If
  the image is not already loaded, the suite downloads the archive, loads it,
  and verifies the configured image tag. The URL must be reachable from the DUT.
- `DOCKER_TEST_DOWNLOAD_TIMEOUT`: download deadline in seconds; defaults to
  `300`.
- `DOCKER_TEST_ALLOW_PULL`: set to `true` to explicitly allow a bounded
  registry pull when no archive URL is provided.

The suite removes only its unique temporary image tag, its named test container,
and its archive. Docker operations, including an explicitly enabled pull,
save, load, and cleanup, use finite deadlines.
