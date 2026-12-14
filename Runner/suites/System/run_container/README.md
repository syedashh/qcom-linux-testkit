# run_container

Runs a foreground Alpine container and checks its output, then starts a
detached Alpine container and verifies that Docker lists it as running.

## Parameters

- `DOCKER_TEST_IMAGE`: image used for the test; defaults to `alpine:latest`.
  The image must already be loaded locally. Set `DOCKER_TEST_ALLOW_PULL=true`
  to explicitly allow a bounded registry pull.

The foreground container is named so TestKit cleanup can remove it if a command
times out. The detached container is also removed during finalization. Docker
operations and cleanup use finite deadlines.
