#!/bin/sh
# Copyright (c) Qualcomm Technologies, Inc. and/or its subsidiaries.
# SPDX-License-Identifier: BSD-3-Clause

SCRIPT_DIR="$(CDPATH='' cd "$(dirname "$0")" && pwd)" || exit 1
. "$SCRIPT_DIR/../../../init_env"
. "$TOOLS/functestlib.sh"
TEST_ID=get_active_container
test_result_init "$TEST_ID" "$SCRIPT_DIR/$TEST_ID.res" || exit 1
runner_install_bounded_timeout_cleanup

IMAGE="${DOCKER_TEST_IMAGE:-busybox:latest}"
TEST_TOKEN="$(docker_test_unique_token)"
PERSISTENT_NAME="qtest-active-persistent-$TEST_TOKEN"
AUTOREMOVE_NAME="qtest-active-autoremove-$TEST_TOKEN"
PERSISTENT_CLEANUP_NEEDED=0
AUTOREMOVE_CLEANUP_NEEDED=0

cleanup_test_owned() {
    cleanup_status=0
    if [ "$PERSISTENT_CLEANUP_NEEDED" -eq 1 ]; then
        docker_test_cleanup_container "$PERSISTENT_NAME" || cleanup_status=1
    fi
    if [ "$AUTOREMOVE_CLEANUP_NEEDED" -eq 1 ]; then
        docker_test_cleanup_container "$AUTOREMOVE_NAME" || cleanup_status=1
    fi
    return "$cleanup_status"
}
# shellcheck disable=SC2034 # The sourced result helper invokes this cleanup hook dynamically.
TEST_RESULT_CLEANUP=cleanup_test_owned

if ! command -v docker >/dev/null 2>&1; then
    test_result_finish FAIL "docker command is not installed on the DUT"
fi
docker_test_ensure_image "$IMAGE" 180

log_info "Checking visibility of a stopped container and removal of a --rm container"
PERSISTENT_CLEANUP_NEEDED=1
docker_test_command "Starting persistent test container" 45 "$SCRIPT_DIR/get_active_container_persistent_run.log" \
    run -d --name "$PERSISTENT_NAME" "$IMAGE" sh -c 'exec sleep 30'
PERSISTENT_ID=$(sed -n '1p' "$SCRIPT_DIR/get_active_container_persistent_run.log" | tr -d '\r')
case "$PERSISTENT_ID" in
    ''|*[!a-fA-F0-9]*) test_result_finish FAIL "Docker did not return a valid persistent container ID" ;;
esac

docker_test_command "Listing active containers" 30 "$SCRIPT_DIR/get_active_container_active_list.log" \
    ps --no-trunc --filter "id=$PERSISTENT_ID" --format '{{.ID}}'
if ! grep -Fxq "$PERSISTENT_ID" "$SCRIPT_DIR/get_active_container_active_list.log"; then
    test_result_finish FAIL "Persistent test container was not listed while running"
fi

docker_test_command "Stopping persistent test container" 30 "$SCRIPT_DIR/get_active_container_persistent_stop.log" \
    stop --time 5 "$PERSISTENT_ID"
docker_test_command "Inspecting persistent container state" 30 "$SCRIPT_DIR/get_active_container_persistent_state.log" \
    inspect --format '{{.State.Status}}' "$PERSISTENT_ID"
if [ "$(tr -d '\r' < "$SCRIPT_DIR/get_active_container_persistent_state.log")" != "exited" ]; then
    test_result_finish FAIL "Persistent container was not retained in the exited state"
fi

docker_test_command "Listing all containers" 30 "$SCRIPT_DIR/get_active_container_all_list.log" \
    ps -a --no-trunc --format '{{.ID}}'
if ! grep -Fxq "$PERSISTENT_ID" "$SCRIPT_DIR/get_active_container_all_list.log"; then
    test_result_finish FAIL "Stopped persistent container was missing from docker ps -a"
fi

AUTOREMOVE_CLEANUP_NEEDED=1
docker_test_command "Starting auto-remove test container" 45 "$SCRIPT_DIR/get_active_container_autoremove_run.log" \
    run -d --rm --name "$AUTOREMOVE_NAME" "$IMAGE" sh -c 'exec sleep 30'
AUTOREMOVE_ID=$(sed -n '1p' "$SCRIPT_DIR/get_active_container_autoremove_run.log" | tr -d '\r')
case "$AUTOREMOVE_ID" in
    ''|*[!a-fA-F0-9]*) test_result_finish FAIL "Docker did not return a valid auto-remove container ID" ;;
esac

docker_test_command "Verifying auto-remove container is active" 30 "$SCRIPT_DIR/get_active_container_autoremove_active.log" \
    ps --no-trunc --filter "id=$AUTOREMOVE_ID" --format '{{.ID}}'
if ! grep -Fxq "$AUTOREMOVE_ID" "$SCRIPT_DIR/get_active_container_autoremove_active.log"; then
    test_result_finish FAIL "Auto-remove container was not listed while running"
fi

docker_test_command "Stopping auto-remove container" 30 "$SCRIPT_DIR/get_active_container_autoremove_stop.log" \
    stop --time 5 "$AUTOREMOVE_ID"
attempt=0
AUTOREMOVE_REMOVED=0
while [ "$attempt" -lt 10 ]; do
    docker_test_run 5 "$SCRIPT_DIR/get_active_container_autoremove_list.log" \
        ps -a --no-trunc --filter "id=$AUTOREMOVE_ID" --format '{{.ID}}'
    if [ "$DOCKER_TEST_CMD_TIMED_OUT" -eq 1 ]; then
        test_result_finish FAIL "Checking auto-remove container listing timed out"
    fi
    if [ "$DOCKER_TEST_CMD_STATUS" -ne 0 ]; then
        test_result_finish FAIL "docker ps -a failed while checking auto-remove behavior"
    fi
    if ! grep -Fxq "$AUTOREMOVE_ID" "$SCRIPT_DIR/get_active_container_autoremove_list.log"; then
        AUTOREMOVE_REMOVED=1
        break
    fi
    attempt=$((attempt + 1))
    sleep 1
done
if [ "$AUTOREMOVE_REMOVED" -ne 1 ]; then
    test_result_finish FAIL "Container started with --rm remained in docker ps -a after the bounded wait"
fi

test_result_record PASS "Running containers are listed, stopped containers are retained, and --rm containers are removed"
test_result_finish
