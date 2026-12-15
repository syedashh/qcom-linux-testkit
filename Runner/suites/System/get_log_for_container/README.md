# get_log_for_container

Starts a short-lived BusyBox container, waits for it to exit, and verifies that
`docker logs` returns its expected output markers.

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

## Behavior

The suite retains the run, wait, logs, and cleanup command output. Container
cleanup is registered with the shared TestKit result finalizer, so a cleanup
failure changes the testcase result to FAIL.
