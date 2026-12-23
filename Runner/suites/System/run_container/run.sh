#!/bin/sh
# Copyright (c) Qualcomm Technologies, Inc. and/or its subsidiaries.
# SPDX-License-Identifier: BSD-3-Clause

SCRIPT_DIR="$(CDPATH='' cd "$(dirname "$0")" && pwd)" || exit 1
. "$SCRIPT_DIR/../../../init_env"
. "$TOOLS/functestlib.sh"
TEST_ID=run_container
test_result_init "$TEST_ID" "$SCRIPT_DIR/$TEST_ID.res" || exit 1
runner_install_bounded_timeout_cleanup

IMAGE="${DOCKER_TEST_IMAGE:-alpine:latest}"
TEST_TOKEN="$(docker_test_unique_token)"
FOREGROUND_NAME="qtest-run-foreground-$TEST_TOKEN"
DETACHED_NAME="qtest-run-detached-$TEST_TOKEN"
FOREGROUND_CLEANUP_NEEDED=0
DETACHED_CLEANUP_NEEDED=0

cleanup_test_owned() {
    cleanup_status=0
    if [ "$FOREGROUND_CLEANUP_NEEDED" -eq 1 ]; then
        docker_test_cleanup_container "$FOREGROUND_NAME" || cleanup_status=1
    fi
    if [ "$DETACHED_CLEANUP_NEEDED" -eq 1 ]; then
        docker_test_cleanup_container "$DETACHED_NAME" || cleanup_status=1
    fi
    return "$cleanup_status"
}
# shellcheck disable=SC2034 # The sourced result helper invokes this cleanup hook dynamically.
TEST_RESULT_CLEANUP=cleanup_test_owned

if ! command -v docker >/dev/null 2>&1; then
    test_result_finish FAIL "docker command is not installed on the DUT"
fi
docker_test_ensure_image "$IMAGE" 240

log_info "Running a foreground Alpine container with automatic removal"
FOREGROUND_CLEANUP_NEEDED=1
docker_test_command "Running foreground container" 90 \
    "$SCRIPT_DIR/run_container_foreground.log" run --rm --name "$FOREGROUND_NAME" "$IMAGE" \
    sh -c 'echo CONTAINER_READY'
if ! grep -Fxq "CONTAINER_READY" "$SCRIPT_DIR/run_container_foreground.log"; then
    test_result_finish FAIL "Foreground container did not print its readiness marker"
fi

log_info "Starting a detached Alpine container for listing/state checks"
DETACHED_CLEANUP_NEEDED=1
docker_test_command "Starting detached container" 60 "$SCRIPT_DIR/run_container_detached.log" \
    run -d --name "$DETACHED_NAME" "$IMAGE" sh -c 'exec sleep 30'
CONTAINER_ID=$(sed -n '1p' "$SCRIPT_DIR/run_container_detached.log" | tr -d '\r')
case "$CONTAINER_ID" in
    ''|*[!a-fA-F0-9]*) test_result_finish FAIL "Detached docker run did not return a valid container ID" ;;
esac

docker_test_command "Listing containers" 30 "$SCRIPT_DIR/run_container_list.log" \
    ps -a --no-trunc --format '{{.ID}}'
if ! grep -Fxq "$CONTAINER_ID" "$SCRIPT_DIR/run_container_list.log"; then
    test_result_finish FAIL "Detached container was missing from docker ps -a"
fi

docker_test_command "Inspecting detached container state" 30 "$SCRIPT_DIR/run_container_state.log" \
    inspect --format '{{.State.Running}}' "$CONTAINER_ID"
if [ "$(tr -d '\r' < "$SCRIPT_DIR/run_container_state.log")" != "true" ]; then
    test_result_finish FAIL "Detached container is not running"
fi

test_result_record PASS "Foreground and detached containers ran successfully; the detached container was listed as running"
test_result_finish
