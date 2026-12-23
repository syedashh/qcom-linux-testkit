#!/bin/sh
# Copyright (c) Qualcomm Technologies, Inc. and/or its subsidiaries.
# SPDX-License-Identifier: BSD-3-Clause

SCRIPT_DIR="$(CDPATH='' cd "$(dirname "$0")" && pwd)" || exit 1
. "$SCRIPT_DIR/../../../init_env"
. "$TOOLS/functestlib.sh"
TEST_ID=stop_container
test_result_init "$TEST_ID" "$SCRIPT_DIR/$TEST_ID.res" || exit 1
runner_install_bounded_timeout_cleanup

IMAGE="${DOCKER_TEST_IMAGE:-busybox:latest}"
TEST_TOKEN="$(docker_test_unique_token)"
CONTAINER_NAME="qtest-stop-$TEST_TOKEN"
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
docker_test_command "Starting stop test container" 45 "$SCRIPT_DIR/stop_container_run.log" \
    run -d --name "$CONTAINER_NAME" "$IMAGE" sh -c 'exec sleep 30'
CONTAINER_ID=$(sed -n '1p' "$SCRIPT_DIR/stop_container_run.log" | tr -d '\r')
case "$CONTAINER_ID" in
    ''|*[!a-fA-F0-9]*) test_result_finish FAIL "docker run did not return a valid container ID" ;;
esac

docker_test_command "Verifying container is running" 30 "$SCRIPT_DIR/stop_container_running.log" \
    ps --no-trunc --filter "id=$CONTAINER_ID" --format '{{.ID}}'
if ! grep -Fxq "$CONTAINER_ID" "$SCRIPT_DIR/stop_container_running.log"; then
    test_result_finish FAIL "Container was not listed as running before docker stop"
fi

docker_test_command "Stopping test container" 30 "$SCRIPT_DIR/stop_container_stop.log" \
    stop --time 5 "$CONTAINER_ID"
docker_test_command "Verifying stopped container is absent from docker ps" 30 \
    "$SCRIPT_DIR/stop_container_active_after_stop.log" \
    ps --no-trunc --filter "id=$CONTAINER_ID" --format '{{.ID}}'
if grep -Fxq "$CONTAINER_ID" "$SCRIPT_DIR/stop_container_active_after_stop.log"; then
    test_result_finish FAIL "Stopped container remained in docker ps"
fi

docker_test_command "Verifying stopped container remains in docker ps -a" 30 \
    "$SCRIPT_DIR/stop_container_all_after_stop.log" \
    ps -a --no-trunc --filter "id=$CONTAINER_ID" --format '{{.ID}}'
if ! grep -Fxq "$CONTAINER_ID" "$SCRIPT_DIR/stop_container_all_after_stop.log"; then
    test_result_finish FAIL "Stopped container was not retained in docker ps -a"
fi

docker_test_command "Inspecting stopped container state" 30 \
    "$SCRIPT_DIR/stop_container_state.log" inspect --format '{{.State.Status}}' "$CONTAINER_ID"
if [ "$(tr -d '\r' < "$SCRIPT_DIR/stop_container_state.log")" != "exited" ]; then
    test_result_finish FAIL "Stopped container did not enter the exited state"
fi

test_result_record PASS "docker stop stopped the container, retained it as exited, and removed it from docker ps"
test_result_finish
