# save_docker_image

Uses a local source image, creates a unique temporary image tag, saves
it to a tar archive, removes the temporary tag, reloads the archive, and runs a
container from the restored image.

## Parameters

- `DOCKER_TEST_IMAGE`: source image; defaults to `busybox:latest`. The image
  must already be loaded locally. Set `DOCKER_TEST_ALLOW_PULL=true` to
  explicitly allow a bounded registry pull.

The suite removes only its unique temporary image tag, its named test container,
and its archive. Docker operations, including an explicitly enabled pull,
save, load, and cleanup, use finite deadlines.
