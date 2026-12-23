#!/bin/sh
# Copyright (c) Qualcomm Technologies, Inc. and/or its subsidiaries.
# SPDX-License-Identifier: BSD-3-Clause

SCRIPT_DIR="$(CDPATH='' cd "$(dirname "$0")" && pwd)" || exit 1
. "$SCRIPT_DIR/../../../init_env"
. "$TOOLS/functestlib.sh"
TEST_ID=remove_container
test_result_init "$TEST_ID" "$SCRIPT_DIR/$TEST_ID.res" || exit 1
runner_install_bounded_timeout_cleanup

IMAGE="${DOCKER_TEST_IMAGE:-busybox:latest}"
TEST_TOKEN="$(docker_test_unique_token)"
CONTAINER_NAME="qtest-remove-$TEST_TOKEN"
CONTAINER_CLEANUP_NEEDED=0

cleanup_test_owned() {
    [ "$CONTAINER_CLEANUP_NEEDED" -eq 1 ] || return 0
    docker_test_cleanup_container "$CONTAINER_NAME"
}
# shellcheck disable=SC2034 # The sourced result helper invokes this cleanup hook dynamically.
TEST_RESULT_CLEANUP=cleanup_test_owned

if ! command -v docker >/dev/null 2>&1; then
    test_result_finish FAIL "docker command is not installed on the DUT"
fi
docker_test_ensure_image "$IMAGE" 180

CONTAINER_CLEANUP_NEEDED=1
docker_test_command "Creating stopped test container" 45 \
    "$SCRIPT_DIR/remove_container_create.log" create --name "$CONTAINER_NAME" "$IMAGE" sh -c 'exit 0'
CONTAINER_ID=$(sed -n '1p' "$SCRIPT_DIR/remove_container_create.log" | tr -d '\r')
case "$CONTAINER_ID" in
    ''|*[!a-fA-F0-9]*) test_result_finish FAIL "docker create did not return a valid container ID" ;;
esac

docker_test_command "Verifying container before removal" 30 \
    "$SCRIPT_DIR/remove_container_before.log" ps -a --no-trunc --filter "id=$CONTAINER_ID" --format '{{.ID}}'
if ! grep -Fxq "$CONTAINER_ID" "$SCRIPT_DIR/remove_container_before.log"; then
    test_result_finish FAIL "Created test container was not present in docker ps -a"
fi

docker_test_command "Removing test container" 30 \
    "$SCRIPT_DIR/remove_container_remove.log" rm "$CONTAINER_ID"
CONTAINER_CLEANUP_NEEDED=0

docker_test_command "Verifying removed container is absent" 30 \
    "$SCRIPT_DIR/remove_container_after.log" ps -a --no-trunc --filter "id=$CONTAINER_ID" --format '{{.ID}}'
if grep -Fxq "$CONTAINER_ID" "$SCRIPT_DIR/remove_container_after.log"; then
    test_result_finish FAIL "Container remained visible in docker ps -a after docker rm"
fi

test_result_record PASS "docker rm removed the test container from docker ps -a"
test_result_finish
