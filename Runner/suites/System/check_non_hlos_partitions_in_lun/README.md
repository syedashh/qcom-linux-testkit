<!-- Copyright (c) Qualcomm Technologies, Inc. and/or its subsidiaries. -->
<!-- SPDX-License-Identifier: BSD-3-Clause -->

# check_non_hlos_partitions_in_lun

Checks that accepted DTB, TZ, and XBL partition names are present on one
SCSI block device, which represents one LUN for this test.

## Names checked

The accepted exact partition names are:

- dtb, dtb_a, or dtb_b
- tz, tz_a, or tz_b
- xbl, xbl_a, or xbl_b

Names such as xbl_ramdump_a and xbl_config_a do not count as XBL boot
partitions.

## Requirements

- The target must expose UFS storage through SCSI block devices.
- parted and awk must be available on the DUT.
- The runner needs permission to read the partition tables.
- The testkit Runner directory and shared utilities must be present.
- The suite directory must be writable for results and evidence.

The test only reads the SCSI inventory and partition tables; it does not
modify storage or device state.

The runner discovers SCSI devices through /sys/bus/scsi/devices and maps each
SCSI address to its block device through that device's block entry. It reads
each table using parted -m -s with a 20-second bound.

## Run

From the repository root:

    cd Runner/suites/System/check_non_hlos_partitions_in_lun
    ./run.sh

The LAVA definition is
check_non_hlos_partitions_in_lun.yaml.

## Results and evidence

The result is written to check_non_hlos_partitions_in_lun.res. Unique
partition-table and timeout logs are stored under
results/check_non_hlos_partitions_in_lun/.

- PASS means one SCSI LUN contains at least one accepted name from each
  partition group.
- FAIL means a SCSI disk was found but the tools, partition table, or required
  names could not be validated.
- SKIP means the device exposes no SCSI block disks, so the UFS check does not
  apply.
