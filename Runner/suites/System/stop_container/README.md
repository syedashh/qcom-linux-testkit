# stop_container

Starts a uniquely named BusyBox container, stops it, and verifies that it leaves
`docker ps` but remains in `docker ps -a` with the `exited` state.

## Parameters

- `DOCKER_TEST_IMAGE`: image used for the test; defaults to
  `busybox:latest`. The image must already be loaded locally. Set
  `DOCKER_TEST_ALLOW_PULL=true` to explicitly allow a bounded registry pull.

Test-owned state is removed through TestKit finalization. Every Docker
operation and cleanup command uses a finite deadline.
