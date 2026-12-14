# get_active_container

Checks Docker container visibility across running, stopped, and auto-remove
states using uniquely named test containers.

## Parameters

- `DOCKER_TEST_IMAGE`: image used by the test; defaults to
  `busybox:latest`. The image must already be loaded locally. Set
  `DOCKER_TEST_ALLOW_PULL=true` to explicitly allow a bounded registry pull.

## Behavior

The suite verifies that a running container appears in `docker ps`, a stopped
container remains in `docker ps -a`, and a stopped container started with
`--rm` disappears. Cleanup removes any test-owned containers. Docker
operations, polling checks, and cleanup use finite deadlines.
