#!/bin/sh
# Copyright (c) Qualcomm Technologies, Inc. and/or its subsidiaries.
# SPDX-License-Identifier: BSD-3-Clause

SCRIPT_DIR="$(CDPATH='' cd "$(dirname "$0")" && pwd)" || exit 1
. "$SCRIPT_DIR/../../../init_env"
. "$TOOLS/functestlib.sh"
TEST_ID=check_docker_image
test_result_init "$TEST_ID" "$SCRIPT_DIR/$TEST_ID.res" || exit 1
runner_install_bounded_timeout_cleanup

IMAGE="${DOCKER_TEST_IMAGE:-alpine:latest}"
if ! command -v docker >/dev/null 2>&1; then
    test_result_finish FAIL "docker command is not installed on the DUT"
fi

log_info "Checking for the exact image reference in the local Docker image list: $IMAGE"
docker_test_command "docker images" 30 "$SCRIPT_DIR/check_docker_image_images.log" \
    images --format '{{.Repository}}:{{.Tag}}'

if ! grep -Fxq "$IMAGE" "$SCRIPT_DIR/check_docker_image_images.log"; then
    test_result_finish FAIL "Image $IMAGE is not present in the local Docker image list"
fi

test_result_record PASS "Image $IMAGE is present in the local Docker image list"
test_result_finish
