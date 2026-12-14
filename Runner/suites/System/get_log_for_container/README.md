# get_log_for_container

Starts a short-lived BusyBox container, waits for it to exit, and verifies that
`docker logs` returns its expected output markers.

## Parameters

- `DOCKER_TEST_IMAGE`: image used for the test; defaults to
  `busybox:latest`. The image must already be loaded locally. Set
  `DOCKER_TEST_ALLOW_PULL=true` to explicitly allow a bounded registry pull.

## Behavior

The suite retains the run, wait, logs, and cleanup command output. Container
cleanup is registered with the shared TestKit result finalizer, so a cleanup
failure changes the testcase result to FAIL.
