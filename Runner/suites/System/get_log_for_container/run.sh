#!/bin/sh
# Copyright (c) Qualcomm Technologies, Inc. and/or its subsidiaries.
# SPDX-License-Identifier: BSD-3-Clause

SCRIPT_DIR="$(CDPATH='' cd "$(dirname "$0")" && pwd)" || exit 1
. "$SCRIPT_DIR/../../../init_env"
. "$TOOLS/functestlib.sh"
TEST_ID=get_log_for_container
test_result_init "$TEST_ID" "$SCRIPT_DIR/$TEST_ID.res" || exit 1
runner_install_bounded_timeout_cleanup

IMAGE="${DOCKER_TEST_IMAGE:-busybox:latest}"
TEST_TOKEN="$(docker_test_unique_token)"
CONTAINER_NAME="qtest-logs-$TEST_TOKEN"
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
docker_test_command "Starting log test container" 45 "$SCRIPT_DIR/get_log_for_container_run.log" \
    run -d --name "$CONTAINER_NAME" "$IMAGE" sh -c 'echo LOG_TEST_START; echo expected-log-line; echo LOG_TEST_END; exec sleep 3'
CONTAINER_ID=$(sed -n '1p' "$SCRIPT_DIR/get_log_for_container_run.log" | tr -d '\r')
case "$CONTAINER_ID" in
    ''|*[!a-fA-F0-9]*) test_result_finish FAIL "docker run did not return a valid container ID" ;;
esac

docker_test_command "Waiting for log test container" 15 "$SCRIPT_DIR/get_log_for_container_wait.log" wait "$CONTAINER_ID"
if [ "$(tr -d '\r' < "$SCRIPT_DIR/get_log_for_container_wait.log")" != "0" ]; then
    test_result_finish FAIL "Log test container did not exit successfully"
fi

docker_test_command "Reading container logs" 30 "$SCRIPT_DIR/get_log_for_container_logs.log" logs "$CONTAINER_ID"
for marker in LOG_TEST_START expected-log-line LOG_TEST_END; do
    if ! grep -Fxq "$marker" "$SCRIPT_DIR/get_log_for_container_logs.log"; then
        test_result_finish FAIL "docker logs output is missing marker: $marker"
    fi
done

test_result_record PASS "docker logs returned all expected output from the test container"
test_result_finish
