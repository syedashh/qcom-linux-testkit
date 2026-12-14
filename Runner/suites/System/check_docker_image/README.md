# check_docker_image

Checks whether the requested image tag is already present on the DUT. The
suite does not pull an image, so it can report a missing prerequisite directly.

## Parameters

- `DOCKER_TEST_IMAGE`: full repository and tag to check; defaults to
  `alpine:latest`.

## Behavior

The suite runs `docker images --format` with a 30-second deadline and matches
the complete repository-and-tag value. Docker command output is retained in
`check_docker_image_images.log`; the result is published as
`check_docker_image.res`.
