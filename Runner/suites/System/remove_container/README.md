# remove_container

Creates a uniquely named stopped container, confirms it is listed, removes it
with `docker rm`, and verifies it is absent from `docker ps -a`.

## Parameters

- `DOCKER_TEST_IMAGE`: image used to create the container; defaults to
  `busybox:latest`. The image must already be loaded locally. Set
  `DOCKER_TEST_ALLOW_PULL=true` to explicitly allow a bounded registry pull.

The test-owned container is removed by TestKit cleanup on early failures.
All Docker operations, including cleanup, use bounded deadlines.
