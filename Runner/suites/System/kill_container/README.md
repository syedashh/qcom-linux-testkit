# kill_container

Starts an Alpine container that stays running, kills it, then checks its state
and visibility in `docker ps -a`.

## Parameters

- `DOCKER_TEST_IMAGE`: image used for the test; defaults to
  `alpine:latest`. The image must already be loaded locally. Set
  `DOCKER_TEST_ALLOW_PULL=true` to explicitly allow a bounded registry pull.

## Behavior

The test container receives a unique name. All Docker operations, including
cleanup, use the shared bounded-timeout helper. TestKit finalization removes
the owned container and fails the result if cleanup cannot complete.
