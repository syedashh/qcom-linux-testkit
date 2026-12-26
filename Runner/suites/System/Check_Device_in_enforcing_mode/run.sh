#!/bin/sh
# Copyright (c) Qualcomm Technologies, Inc. and/or its subsidiaries.
# SPDX-License-Identifier: BSD-3-Clause

SCRIPT_DIR="$(CDPATH='' cd "$(dirname "$0")" && pwd)" || exit 1

INIT_ENV=""
SEARCH="$SCRIPT_DIR"
while [ "$SEARCH" != "/" ]; do
    if [ -f "$SEARCH/init_env" ]; then
        INIT_ENV="$SEARCH/init_env"
        break
    fi
    SEARCH=$(dirname "$SEARCH")
done

if [ -z "$INIT_ENV" ]; then
    echo "[ERROR] Could not find init_env, starting at $SCRIPT_DIR" >&2
    exit 1
fi

if [ -z "$__INIT_ENV_LOADED" ]; then
    # shellcheck disable=SC1090
    . "$INIT_ENV"
    __INIT_ENV_LOADED=1
fi

# shellcheck disable=SC1090
. "$INIT_ENV"
# shellcheck disable=SC1091
. "$TOOLS/functestlib.sh"

TESTNAME="Check_Device_in_enforcing_mode"
LAVA_CASE_ID="$TESTNAME"
RES_FILE="$SCRIPT_DIR/$TESTNAME.res"

test_result_init "$LAVA_CASE_ID" "$RES_FILE" || exit 1
runner_install_bounded_timeout_cleanup

log_info "Checking whether SELinux is available and enforcing"

CURRENT_MODE=""
if command -v sestatus >/dev/null 2>&1; then
    SESTATUS_OUTPUT=$(LC_ALL=C sestatus 2>&1)
    SESTATUS_STATUS=$?
    log_info "sestatus output:"
    while IFS= read -r line || [ -n "$line" ]; do
        log_info "$line"
    done <<EOF
$SESTATUS_OUTPUT
EOF
    if [ "$SESTATUS_STATUS" -ne 0 ]; then
        test_result_finish FAIL "sestatus failed with exit status $SESTATUS_STATUS"
    fi
    CURRENT_MODE=$(
        printf '%s\n' "$SESTATUS_OUTPUT" |
            awk -F: '
                tolower($1) ~ /^[[:space:]]*current mode[[:space:]]*$/ {
                    gsub(/^[[:space:]]+|[[:space:]]+$/, "", $2)
                    print tolower($2)
                    exit
                }
            '
    )
elif command -v getenforce >/dev/null 2>&1; then
    CURRENT_MODE=$(getenforce 2>&1)
    GETENFORCE_STATUS=$?
    if [ "$GETENFORCE_STATUS" -ne 0 ]; then
        test_result_finish FAIL "getenforce failed with exit status $GETENFORCE_STATUS"
    fi
    CURRENT_MODE=$(printf '%s\n' "$CURRENT_MODE" | tr '[:upper:]' '[:lower:]' | tr -d '[:space:]')
elif [ -r /sys/fs/selinux/enforce ]; then
    CURRENT_MODE=$(tr -d '[:space:]' < /sys/fs/selinux/enforce 2>&1)
    case "$CURRENT_MODE" in
        1) CURRENT_MODE="enforcing" ;;
        0) CURRENT_MODE="permissive" ;;
        *) test_result_finish FAIL "Invalid value in /sys/fs/selinux/enforce: $CURRENT_MODE" ;;
    esac
else
    test_result_finish SKIP "SELinux status is unavailable on this image"
fi

if [ -z "$CURRENT_MODE" ]; then
    test_result_finish FAIL "Could not determine the current SELinux mode"
fi

if [ "$CURRENT_MODE" != "enforcing" ]; then
    test_result_finish FAIL "Expected SELinux mode enforcing; found '$CURRENT_MODE'"
fi

test_result_record PASS "SELinux is in enforcing mode"
test_result_finish
