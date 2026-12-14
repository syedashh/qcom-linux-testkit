# diff_container

Verifies that `docker diff` reports `/log.txt` after a test container creates
it in the writable layer.

## Parameters

- `DOCKER_TEST_IMAGE`: image used for the container; defaults to
  `alpine:latest`. The image must already be loaded locally. Set
  `DOCKER_TEST_ALLOW_PULL=true` to explicitly allow a bounded registry pull.

## Behavior

The suite starts a uniquely named detached container, checks for an added-file
entry, and removes the container during TestKit finalization. Every Docker
command, including an explicitly enabled image pull and cleanup, has a finite
deadline. Command logs and the final LAVA result are retained in this directory.
