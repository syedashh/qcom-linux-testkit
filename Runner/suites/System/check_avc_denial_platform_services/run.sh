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

if [ -z "${__INIT_ENV_LOADED:-}" ]; then
    # shellcheck disable=SC1090
    . "$INIT_ENV"
    __INIT_ENV_LOADED=1
fi

# shellcheck disable=SC1090
. "$INIT_ENV"
# shellcheck disable=SC1091
. "$TOOLS/functestlib.sh"

TESTNAME="check_avc_denial_platform_services"
RES_FILE="$SCRIPT_DIR/$TESTNAME.res"

test_result_init "$TESTNAME" "$RES_FILE" || exit 1
runner_install_bounded_timeout_cleanup

get_selinux_mode() {
    SELINUX_MODE=""
    SELINUX_MODE_OUTPUT=""
    SELINUX_MODE_SOURCE=""

    if command -v getenforce >/dev/null 2>&1; then
        SELINUX_MODE_OUTPUT=$(getenforce 2>&1)
        SELINUX_MODE_STATUS=$?
        SELINUX_MODE_SOURCE="getenforce"
        [ "$SELINUX_MODE_STATUS" -eq 0 ] || return 2
        SELINUX_MODE=$(printf '%s\n' "$SELINUX_MODE_OUTPUT" |
            tr '[:upper:]' '[:lower:]' | tr -d '[:space:]')
    elif command -v sestatus >/dev/null 2>&1; then
        SELINUX_MODE_OUTPUT=$(LC_ALL=C sestatus 2>&1)
        SELINUX_MODE_STATUS=$?
        SELINUX_MODE_SOURCE="sestatus"
        [ "$SELINUX_MODE_STATUS" -eq 0 ] || return 2
        SELINUX_MODE=$(
            printf '%s\n' "$SELINUX_MODE_OUTPUT" |
                awk -F: '
                    tolower($1) ~ /^[[:space:]]*current mode[[:space:]]*$/ {
                        gsub(/^[[:space:]]+|[[:space:]]+$/, "", $2)
                        print tolower($2)
                        exit
                    }
                '
        )
    elif [ -r /sys/fs/selinux/enforce ]; then
        SELINUX_MODE_OUTPUT=$(tr -d '[:space:]' < /sys/fs/selinux/enforce 2>&1)
        SELINUX_MODE_SOURCE="/sys/fs/selinux/enforce"
        case "$SELINUX_MODE_OUTPUT" in
            1) SELINUX_MODE="enforcing" ;;
            0) SELINUX_MODE="permissive" ;;
            *) return 2 ;;
        esac
    else
        return 1
    fi

    case "$SELINUX_MODE" in
        enforcing|permissive|disabled) return 0 ;;
        *) return 2 ;;
    esac
}

for required_tool in awk grep sed; do
    if ! command -v "$required_tool" >/dev/null 2>&1; then
        test_result_finish FAIL "Required command not found: $required_tool"
    fi
done

log_info "Checking SELinux mode before reviewing AVC evidence"
get_selinux_mode
SELINUX_MODE_STATUS=$?
if [ "$SELINUX_MODE_STATUS" -eq 1 ]; then
    test_result_finish SKIP "SELinux status is unavailable on this image"
fi
if [ "$SELINUX_MODE_STATUS" -ne 0 ]; then
    test_result_finish FAIL "Could not determine SELinux mode from $SELINUX_MODE_SOURCE"
fi
if [ "$SELINUX_MODE" != "enforcing" ]; then
    test_result_finish SKIP "AVC enforcement check is not applicable while SELinux is $SELINUX_MODE"
fi
log_info "SELinux mode: $SELINUX_MODE (source=$SELINUX_MODE_SOURCE)"

AVC_RUN_DIR=$(test_create_run_directory "$SCRIPT_DIR/results/$TESTNAME") ||
    test_result_finish FAIL "Could not create a unique AVC diagnostics directory"
AVC_KERNEL_DIR="$AVC_RUN_DIR/kernel"
AVC_SNAPSHOT="$AVC_KERNEL_DIR/dmesg_snapshot.log"
AVC_LOG="$AVC_RUN_DIR/avc_denials.log"

log_info "Capturing kernel log with scan_dmesg_errors"
DMESG_ACCESS_STATUS="unavailable"
KERNEL_LOG_JOURNAL_FALLBACK=1
scan_dmesg_errors "$AVC_KERNEL_DIR" 'avc|selinux|audit' '' || true
if [ "$DMESG_ACCESS_STATUS" != "available" ] || [ ! -s "$AVC_SNAPSHOT" ]; then
    test_result_finish FAIL "Kernel-log evidence is unavailable; see $AVC_KERNEL_DIR/dmesg_access.log"
fi

if grep -iE 'avc:[[:space:]]*denied' "$AVC_SNAPSHOT" > "$AVC_LOG"; then
    :
else
    GREP_STATUS=$?
    if [ "$GREP_STATUS" -ne 1 ]; then
        test_result_finish FAIL "Could not search the captured kernel log for AVC denials"
    fi
fi

if [ ! -s "$AVC_LOG" ]; then
    log_info "No AVC denial records found in the captured kernel log"
    test_result_record PASS "No AVC denials found"
    test_result_finish
fi

PLATFORM_DENIALS=""
UNCLASSIFIED_DENIALS=""
while IFS= read -r AVC_ENTRY || [ -n "$AVC_ENTRY" ]; do
    # AVC records explicitly marked permissive=1 are outside the enforcing check.
    if printf '%s\n' "$AVC_ENTRY" | grep -Eq 'permissive=1([^0-9]|$)'; then
        continue
    fi

    AVC_COMM=$(printf '%s\n' "$AVC_ENTRY" | sed -n 's/.*comm="\([^"]*\)".*/\1/p')
    if [ -z "$AVC_COMM" ]; then
        AVC_EXE=$(printf '%s\n' "$AVC_ENTRY" | sed -n 's/.*exe="\([^"]*\)".*/\1/p')
        if [ -n "$AVC_EXE" ]; then
            AVC_COMM=$(printf '%s\n' "$AVC_EXE" | sed 's#.*/##')
        fi
    fi

    if [ -z "$AVC_COMM" ]; then
        log_warn "Cannot identify process for AVC record: $AVC_ENTRY"
        UNCLASSIFIED_DENIALS="$UNCLASSIFIED_DENIALS
$AVC_ENTRY"
        continue
    fi

    case "$AVC_COMM" in
        pd-mapper|\
        systemd-back*|\
        systemd-journal*|\
        systemd-logind|\
        systemd-modules*|\
        systemd-network*|\
        systemd-random*|\
        systemd-remount*|\
        systemd-resolv*|\
        systemd-sysctl|\
        systemd-timesync*|\
        systemd-tmpfiles*|\
        systemd-udev*|\
        systemd-update*|\
        systemd-user*|\
        rsyslog*)
            log_fail "Platform-service AVC denial: $AVC_ENTRY"
            PLATFORM_DENIALS="$PLATFORM_DENIALS
$AVC_ENTRY"
            ;;
    esac
done < "$AVC_LOG"

if [ -n "$PLATFORM_DENIALS" ]; then
    test_result_finish FAIL "Enforcing AVC denial(s) found for platform services; see $AVC_LOG"
fi
if [ -n "$UNCLASSIFIED_DENIALS" ]; then
    test_result_finish FAIL "AVC record(s) lacked process identity; platform-service scope could not be evaluated; see $AVC_LOG"
fi

log_info "No enforcing AVC denials found for the listed platform services"
test_result_record PASS "No enforcing AVC denials found for the listed platform services"
test_result_finish
