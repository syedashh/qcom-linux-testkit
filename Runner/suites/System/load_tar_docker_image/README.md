# load_tar_docker_image

Loads a pre-provisioned Docker image archive, verifies the configured image
reference, and runs a short noninteractive container from it.

## Parameters

- `DOCKER_IMAGE_TAR`: readable archive path on the DUT; defaults to
  `/var/app/busybox.tar.gz`.
- `DOCKER_IMAGE_URL`: optional HTTP(S) URL used to download the archive when
  `DOCKER_IMAGE_TAR` is not already present. The URL must be reachable from the
  DUT.
- `DOCKER_IMAGE_DOWNLOAD_TIMEOUT`: download deadline in seconds; defaults to
  `300`.
- `DOCKER_IMAGE_NAME`: image reference expected from the archive; defaults
  to `busybox:latest`.

The test downloads the archive only when it is missing locally and a URL is
provided. It then loads and inspects the expected image, runs a container, and
removes only the archive it downloaded. Download, loading, and verification
commands have finite deadlines; command output and the final LAVA result are
retained in this suite directory.
