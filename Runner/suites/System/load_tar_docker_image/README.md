# load_tar_docker_image

Loads a pre-provisioned Docker image archive, verifies the configured image
reference, and runs a short noninteractive container from it.

## Parameters

- `DOCKER_IMAGE_TAR`: readable archive path on the DUT; defaults to
  `/var/app/busybox.tar.gz`.
- `DOCKER_IMAGE_NAME`: image reference expected from the archive; defaults
  to `busybox:latest`.

The archive must be present before the test starts. Loading and verification
commands have finite deadlines; command output and the final LAVA result are
retained in this suite directory. This test loads the archive already present
on the DUT; it does not download the archive from S3.
