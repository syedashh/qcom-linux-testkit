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

TESTNAME="check_non_hlos_partitions_in_lun"
LAVA_CASE_ID="$TESTNAME"
RES_FILE="$SCRIPT_DIR/$TESTNAME.res"
SCSI_DEVICE_ROOT="/sys/bus/scsi/devices"
RUN_DIR=""

test_result_init "$LAVA_CASE_ID" "$RES_FILE" || exit 1
runner_install_bounded_timeout_cleanup

if [ ! -d "$SCSI_DEVICE_ROOT" ]; then
    test_result_finish SKIP "SCSI device inventory is unavailable; the UFS LUN check is not applicable"
fi

log_info "Searching SCSI block devices for DTB, TZ, and XBL partitions on one LUN"
FOUND_SCSI_DISK=0
PARTED_CHECKED=0
AWK_CHECKED=0
MATCHED_DISK=""
MATCHED_LUN=""
MATCHED_PARTITIONS=""

for scsi_entry in "$SCSI_DEVICE_ROOT"/*; do
    [ -d "$scsi_entry" ] || continue
    scsi_address=${scsi_entry##*/}
    case "$scsi_address" in
        *:*:*:*) lun_id=${scsi_address##*:} ;;
        *) continue ;;
    esac

    for block_entry in "$scsi_entry"/block/*; do
        [ -e "$block_entry" ] || continue
        disk_name=${block_entry##*/}
        device="/dev/$disk_name"
        FOUND_SCSI_DISK=1

        if [ "$PARTED_CHECKED" -eq 0 ]; then
            PARTED_CHECKED=1
            if ! command -v parted >/dev/null 2>&1; then
                test_result_finish FAIL "parted command not found on the DUT"
            fi
        fi
        if [ "$AWK_CHECKED" -eq 0 ]; then
            AWK_CHECKED=1
            if ! command -v awk >/dev/null 2>&1; then
                test_result_finish FAIL "awk command not found on the DUT"
            fi
        fi

        if [ -z "$RUN_DIR" ]; then
            RUN_DIR=$(test_create_run_directory "$SCRIPT_DIR/results/$TESTNAME") ||
                test_result_finish FAIL "Could not create a unique partition diagnostics directory"
        fi

        PARTED_LOG="$RUN_DIR/$disk_name.parted.log"
        TIMEOUT_LOG="$RUN_DIR/$disk_name.timeout.log"
        log_info "Checking $device (SCSI address $scsi_address, LUN $lun_id)"
        BOUNDED_TIMEOUT_EXPIRED=0
        run_with_bounded_timeout_capture 20 "$TIMEOUT_LOG" \
            parted -m -s "$device" print > "$PARTED_LOG" 2>&1
        PARTED_STATUS=$?
        PARTED_TIMED_OUT=$BOUNDED_TIMEOUT_EXPIRED

        if [ "$PARTED_STATUS" -ne 0 ]; then
            if [ "$PARTED_TIMED_OUT" -eq 1 ]; then
                log_warn "parted timed out for $device; see $TIMEOUT_LOG"
            else
                log_warn "Could not read the partition table from $device (rc=$PARTED_STATUS); see $PARTED_LOG"
            fi
            continue
        fi

        log_file_with_label "PARTED-$disk_name" "$PARTED_LOG" 80
        PARTITION_NAMES_FOUND=$(
            awk -F: '
                $1 ~ /^[0-9]+$/ {
                    name=tolower($6)
                    gsub(/"/, "", name)
                    gsub(/^[[:space:]]+|[[:space:]]+$/, "", name)
                    if (name != "") {
                        print name
                    }
                }
            ' "$PARTED_LOG"
        )

        HAS_DTB=0
        HAS_TZ=0
        HAS_XBL=0
        PARTITION_NAMES=""
        while IFS= read -r partition_name || [ -n "$partition_name" ]; do
            case "$partition_name" in
                dtb|dtb_a|dtb_b)
                    HAS_DTB=1
                    PARTITION_NAMES="$PARTITION_NAMES $partition_name"
                    ;;
                tz|tz_a|tz_b)
                    HAS_TZ=1
                    PARTITION_NAMES="$PARTITION_NAMES $partition_name"
                    ;;
                xbl|xbl_a|xbl_b)
                    HAS_XBL=1
                    PARTITION_NAMES="$PARTITION_NAMES $partition_name"
                    ;;
            esac
        done <<EOF
$PARTITION_NAMES_FOUND
EOF

        if [ "$HAS_DTB" -eq 1 ] && [ "$HAS_TZ" -eq 1 ] && [ "$HAS_XBL" -eq 1 ]; then
            MATCHED_DISK="$device"
            MATCHED_LUN="$lun_id"
            MATCHED_PARTITIONS=$(printf '%s\n' "$PARTITION_NAMES" | awk '{$1=$1; print}')
            break
        fi
    done

    [ -n "$MATCHED_DISK" ] && break
done

if [ "$FOUND_SCSI_DISK" -eq 0 ]; then
    test_result_finish SKIP "No SCSI block devices found; this UFS LUN test is not applicable"
fi

if [ -z "$MATCHED_DISK" ]; then
    test_result_finish FAIL "No single SCSI LUN contains an accepted DTB, TZ, and XBL partition name"
fi

log_info "Found the required partition names on $MATCHED_DISK, SCSI LUN $MATCHED_LUN: $MATCHED_PARTITIONS"
test_result_record PASS "DTB, TZ, and XBL partitions are present on the same SCSI LUN ($MATCHED_LUN)"
test_result_finish
