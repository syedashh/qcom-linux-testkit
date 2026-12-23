#!/bin/sh
# Copyright (c) Qualcomm Technologies, Inc. and/or its subsidiaries.
# SPDX-License-Identifier: BSD-3-Clause

SCRIPT_DIR="$(CDPATH='' cd "$(dirname "$0")" && pwd)" || exit 1
. "$SCRIPT_DIR/../../../init_env"
. "$TOOLS/functestlib.sh"
TEST_ID=save_docker_image
test_result_init "$TEST_ID" "$SCRIPT_DIR/$TEST_ID.res" || exit 1
runner_install_bounded_timeout_cleanup

SOURCE_IMAGE="${DOCKER_TEST_IMAGE:-busybox:latest}"
TEST_TOKEN="$(docker_test_unique_token)"
TEST_IMAGE="qtest/save:testkit-$TEST_TOKEN"
ARCHIVE="$SCRIPT_DIR/save_docker_image-$TEST_TOKEN.tar"
CONTAINER_NAME="qtest-save-image-$TEST_TOKEN"
TEST_IMAGE_CREATED=0
CONTAINER_CLEANUP_NEEDED=0

cleanup_test_owned() {
    cleanup_status=0
    if [ "$CONTAINER_CLEANUP_NEEDED" -eq 1 ]; then
        docker_test_cleanup_container "$CONTAINER_NAME" || cleanup_status=1
    fi
    if [ "$TEST_IMAGE_CREATED" -eq 1 ]; then
        docker_test_cleanup_image "$TEST_IMAGE" || cleanup_status=1
    fi
    if [ -e "$ARCHIVE" ] && ! rm -f "$ARCHIVE"; then
        log_fail "Could not remove temporary image archive: $ARCHIVE"
        cleanup_status=1
    fi
    return "$cleanup_status"
}
# shellcheck disable=SC2034 # The sourced result helper invokes this cleanup hook dynamically.
TEST_RESULT_CLEANUP=cleanup_test_owned

if ! command -v docker >/dev/null 2>&1; then
    test_result_finish FAIL "docker command is not installed on the DUT"
fi
if ! command -v grep >/dev/null 2>&1; then
    test_result_finish FAIL "grep is required to validate container output"
fi
docker_test_ensure_image "$SOURCE_IMAGE" 240

log_info "Creating a unique temporary image tag: $TEST_IMAGE"
TEST_IMAGE_CREATED=1
docker_test_command "Tagging source image" 30 "$SCRIPT_DIR/save_docker_image_tag.log" \
    tag "$SOURCE_IMAGE" "$TEST_IMAGE"
if [ -e "$ARCHIVE" ] && ! rm -f "$ARCHIVE"; then
    test_result_finish FAIL "Could not remove stale archive: $ARCHIVE"
fi

docker_test_command "Saving temporary image" 120 "$SCRIPT_DIR/save_docker_image_save.log" \
    save -o "$ARCHIVE" "$TEST_IMAGE"
if [ ! -s "$ARCHIVE" ]; then
    test_result_finish FAIL "docker save did not create a non-empty archive"
fi
log_info "Saved archive size: $(wc -c < "$ARCHIVE") bytes"

# Remove this test's tag before loading to prove that docker load restores it.
docker_test_command "Removing temporary tag before reload" 30 \
    "$SCRIPT_DIR/save_docker_image_remove_before_load.log" image rm "$TEST_IMAGE"
docker_test_command "Loading saved archive" 120 "$SCRIPT_DIR/save_docker_image_load.log" \
    load -i "$ARCHIVE"
docker_test_command "Inspecting reloaded image" 30 "$SCRIPT_DIR/save_docker_image_inspect.log" \
    image inspect "$TEST_IMAGE"

CONTAINER_CLEANUP_NEEDED=1
docker_test_command "Running container from reloaded image" 60 \
    "$SCRIPT_DIR/save_docker_image_run.log" run --rm --name "$CONTAINER_NAME" "$TEST_IMAGE" \
    sh -c 'echo SAVE_LOAD_IMAGE_READY'
if ! grep -Fxq "SAVE_LOAD_IMAGE_READY" "$SCRIPT_DIR/save_docker_image_run.log"; then
    test_result_finish FAIL "Container from reloaded image did not print the expected marker"
fi

test_result_record PASS "Image was saved, removed, reloaded, inspected, and run successfully"
test_result_finish
