#!/bin/sh
# Copyright (c) Qualcomm Technologies, Inc. and/or its subsidiaries.
# SPDX-License-Identifier: BSD-3-Clause

SCRIPT_DIR="$(CDPATH='' cd "$(dirname "$0")" && pwd)" || exit 1
. "$SCRIPT_DIR/../../../init_env"
. "$TOOLS/functestlib.sh"
TEST_ID=kill_container
test_result_init "$TEST_ID" "$SCRIPT_DIR/$TEST_ID.res" || exit 1
runner_install_bounded_timeout_cleanup

IMAGE="${DOCKER_TEST_IMAGE:-alpine:latest}"
TEST_TOKEN="$(docker_test_unique_token)"
CONTAINER_NAME="qtest-kill-$TEST_TOKEN"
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
docker_test_command "Starting kill test container" 45 "$SCRIPT_DIR/kill_container_run.log" \
    run -d --name "$CONTAINER_NAME" "$IMAGE" sh -c 'exec sleep 30'
CONTAINER_ID=$(sed -n '1p' "$SCRIPT_DIR/kill_container_run.log" | tr -d '\r')
case "$CONTAINER_ID" in
    ''|*[!a-fA-F0-9]*) test_result_finish FAIL "docker run did not return a valid container ID" ;;
esac

docker_test_command "Checking container is running" 30 "$SCRIPT_DIR/kill_container_running.log" \
    ps --no-trunc --filter "id=$CONTAINER_ID" --format '{{.ID}}'
if ! grep -Fxq "$CONTAINER_ID" "$SCRIPT_DIR/kill_container_running.log"; then
    test_result_finish FAIL "Container was not listed as running before docker kill"
fi

docker_test_command "Killing test container" 30 "$SCRIPT_DIR/kill_container_kill.log" kill "$CONTAINER_ID"
docker_test_command "Inspecting killed container state" 30 "$SCRIPT_DIR/kill_container_state.log" \
    inspect --format '{{.State.Status}}' "$CONTAINER_ID"
if [ "$(tr -d '\r' < "$SCRIPT_DIR/kill_container_state.log")" != "exited" ]; then
    test_result_finish FAIL "Killed container did not enter the exited state"
fi

docker_test_command "Checking killed container remains listed" 30 "$SCRIPT_DIR/kill_container_list.log" \
    ps -a --no-trunc --filter "id=$CONTAINER_ID" --format '{{.ID}}'
if ! grep -Fxq "$CONTAINER_ID" "$SCRIPT_DIR/kill_container_list.log"; then
    test_result_finish FAIL "Killed container was not retained in docker ps -a"
fi

test_result_record PASS "docker kill stopped the running container and it remains listed as exited"
test_result_finish
