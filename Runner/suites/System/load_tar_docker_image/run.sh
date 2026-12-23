#!/bin/sh
# Copyright (c) Qualcomm Technologies, Inc. and/or its subsidiaries.
# SPDX-License-Identifier: BSD-3-Clause

SCRIPT_DIR="$(CDPATH='' cd "$(dirname "$0")" && pwd)" || exit 1
. "$SCRIPT_DIR/../../../init_env"
. "$TOOLS/functestlib.sh"
TEST_ID=load_tar_docker_image
test_result_init "$TEST_ID" "$SCRIPT_DIR/$TEST_ID.res" || exit 1
runner_install_bounded_timeout_cleanup

IMAGE_TAR="${DOCKER_IMAGE_TAR:-/var/app/busybox.tar.gz}"
IMAGE_URL="${DOCKER_IMAGE_URL:-}"
IMAGE_NAME="${DOCKER_IMAGE_NAME:-busybox:latest}"
TEST_TOKEN="$(docker_test_unique_token)"
CONTAINER_NAME="qtest-load-tar-$TEST_TOKEN"
CONTAINER_CLEANUP_NEEDED=0
ARCHIVE_DOWNLOADED=0

cleanup_test_owned() {
    cleanup_status=0
    if [ "$CONTAINER_CLEANUP_NEEDED" -eq 1 ]; then
        docker_test_cleanup_container "$CONTAINER_NAME" || cleanup_status=1
    fi
    if [ "$ARCHIVE_DOWNLOADED" -eq 1 ] && [ -f "$IMAGE_TAR" ]; then
        if rm -f "$IMAGE_TAR"; then
            log_info "Removed downloaded Docker image archive"
        else
            log_fail "Could not remove downloaded Docker image archive: $IMAGE_TAR"
            cleanup_status=1
        fi
    fi
    return "$cleanup_status"
}
# shellcheck disable=SC2034 # The sourced result helper invokes this cleanup hook dynamically.
TEST_RESULT_CLEANUP=cleanup_test_owned

if ! command -v docker >/dev/null 2>&1; then
    test_result_finish FAIL "docker command is not installed on the DUT"
fi
if { [ ! -f "$IMAGE_TAR" ] || [ ! -r "$IMAGE_TAR" ]; } && [ -n "$IMAGE_URL" ]; then
    docker_test_download_archive "$IMAGE_URL" "$IMAGE_TAR" \
        "${DOCKER_IMAGE_DOWNLOAD_TIMEOUT:-300}"
    ARCHIVE_DOWNLOADED=1
fi
if [ ! -f "$IMAGE_TAR" ] || [ ! -r "$IMAGE_TAR" ]; then
    test_result_finish FAIL "Docker image archive is missing or unreadable: $IMAGE_TAR"
fi

log_info "Loading Docker image archive: $IMAGE_TAR"
docker_test_command "docker load" 120 "$SCRIPT_DIR/load_tar_docker_image_load.log" load -i "$IMAGE_TAR"
docker_test_command "Inspecting loaded image $IMAGE_NAME" 30 \
    "$SCRIPT_DIR/load_tar_docker_image_inspect.log" image inspect "$IMAGE_NAME"

CONTAINER_CLEANUP_NEEDED=1
docker_test_command "Running container from loaded image" 60 \
    "$SCRIPT_DIR/load_tar_docker_image_run.log" run --rm --name "$CONTAINER_NAME" "$IMAGE_NAME" \
    sh -c 'echo LOAD_TAR_IMAGE_READY'

if ! grep -Fxq "LOAD_TAR_IMAGE_READY" "$SCRIPT_DIR/load_tar_docker_image_run.log"; then
    test_result_finish FAIL "Container from the loaded image did not print the expected marker"
fi

test_result_record PASS "Image archive loaded, inspected, and used to run a container"
test_result_finish
