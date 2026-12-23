#!/bin/sh
# Copyright (c) Qualcomm Technologies, Inc. and/or its subsidiaries.
# SPDX-License-Identifier: BSD-3-Clause

SCRIPT_DIR="$(CDPATH='' cd "$(dirname "$0")" && pwd)" || exit 1
. "$SCRIPT_DIR/../../../init_env"
. "$TOOLS/functestlib.sh"
TEST_ID=diff_container
test_result_init "$TEST_ID" "$SCRIPT_DIR/$TEST_ID.res" || exit 1
runner_install_bounded_timeout_cleanup

IMAGE="${DOCKER_TEST_IMAGE:-alpine:latest}"
TEST_TOKEN="$(docker_test_unique_token)"
CONTAINER_NAME="qtest-diff-$TEST_TOKEN"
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

log_info "Creating a container that adds /log.txt to its writable layer"
CONTAINER_CLEANUP_NEEDED=1
docker_test_command "Starting diff test container" 45 "$SCRIPT_DIR/diff_container_run.log" \
    run -d --name "$CONTAINER_NAME" "$IMAGE" sh -c 'touch /log.txt; exec sleep 30'
CONTAINER_ID=$(sed -n '1p' "$SCRIPT_DIR/diff_container_run.log" | tr -d '\r')
case "$CONTAINER_ID" in
    ''|*[!a-fA-F0-9]*)
        test_result_finish FAIL "docker run did not return a valid container ID"
        ;;
esac

docker_test_command "docker diff" 30 "$SCRIPT_DIR/diff_container_diff.log" diff "$CONTAINER_ID"
if ! tr -d '\r' < "$SCRIPT_DIR/diff_container_diff.log" |
    grep -Eq '^[[:space:]]*A[[:space:]]+/log\.txt[[:space:]]*$'; then
    test_result_finish FAIL "docker diff did not report /log.txt as added"
fi

test_result_record PASS "docker diff reported /log.txt as an added file"
test_result_finish
