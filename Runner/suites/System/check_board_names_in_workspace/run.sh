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

TESTNAME="check_board_names_in_workspace"
LAVA_CASE_ID="$TESTNAME"
RES_FILE="$SCRIPT_DIR/$TESTNAME.res"
if [ -z "$MACHINE_CONF_DIR" ]; then
    MACHINE_CONF_DIR=""
fi
GITHUB_OWNER="qualcomm-linux"
GITHUB_REPO="meta-qcom"
GITHUB_BRANCH="master"

test_result_init "$LAVA_CASE_ID" "$RES_FILE" || exit 1
runner_install_bounded_timeout_cleanup

if [ -z "$MACHINE_CONF_DIR" ]; then
    test_result_finish SKIP "MACHINE_CONF_DIR is not set; no local machine-configuration workspace was selected"
fi
if [ ! -d "$MACHINE_CONF_DIR" ]; then
    test_result_finish FAIL "Configured machine-configuration directory does not exist: $MACHINE_CONF_DIR"
fi
if ! command -v uname >/dev/null 2>&1; then
    test_result_finish FAIL "uname command not found on the DUT"
fi
if ! command -v curl >/dev/null 2>&1; then
    test_result_finish FAIL "curl command not found; required for the public GitHub check"
fi

BOARD_NAME=$(uname -n 2>/dev/null)
UNAME_STATUS=$?
if [ "$UNAME_STATUS" -ne 0 ]; then
    test_result_finish FAIL "Failed to get the DUT hostname using uname -n"
fi
BOARD_NAME=$(printf '%s' "$BOARD_NAME" | tr -d '\r\n')
case "$BOARD_NAME" in
    ""|*[!A-Za-z0-9._-]*)
        test_result_finish FAIL "Invalid board name returned by uname -n: '$BOARD_NAME'"
        ;;
esac

CONF_NAME="$BOARD_NAME.conf"
LOCAL_CONF="$MACHINE_CONF_DIR/$CONF_NAME"
GITHUB_URL="https://api.github.com/repos/$GITHUB_OWNER/$GITHUB_REPO/contents/conf/machine/$CONF_NAME?ref=$GITHUB_BRANCH"

log_info "DUT hostname: $BOARD_NAME"
log_info "Expected machine configuration: $CONF_NAME"
log_info "Checking local workspace: $LOCAL_CONF"
if [ ! -f "$LOCAL_CONF" ]; then
    log_info "Machine configuration files in $MACHINE_CONF_DIR:"
    ls -1 "$MACHINE_CONF_DIR" 2>&1 || true
    test_result_finish FAIL "$CONF_NAME was not found in the configured local workspace"
fi

log_info "Found $CONF_NAME in the local workspace"
log_info "Checking public GitHub repository: $GITHUB_OWNER/$GITHUB_REPO branch $GITHUB_BRANCH"
HTTP_STATUS=$(
    curl --silent --show-error \
        --location \
        --connect-timeout 10 \
        --max-time 30 \
        --output /dev/null \
        --write-out '%{http_code}' \
        --header "Accept: application/vnd.github+json" \
        "$GITHUB_URL"
)
CURL_STATUS=$?
if [ "$CURL_STATUS" -ne 0 ]; then
    test_result_finish FAIL "GitHub request failed (curl exit status $CURL_STATUS); check network, system time, and CA certificates"
fi
if [ "$HTTP_STATUS" != "200" ]; then
    test_result_finish FAIL "GitHub returned HTTP $HTTP_STATUS for conf/machine/$CONF_NAME on branch $GITHUB_BRANCH"
fi

test_result_record PASS "$CONF_NAME exists in the configured workspace and public GitHub repository"
test_result_finish
