<!-- Copyright (c) Qualcomm Technologies, Inc. and/or its subsidiaries. -->
<!-- SPDX-License-Identifier: BSD-3-Clause -->

# check_avc_denial_platform_services

Checks the captured kernel log for enforcing AVC denials associated with the
platform processes listed below. It does not change SELinux state.

## Scope

The check matches process names for **pd-mapper**, selected systemd services
(backlight, journal, logind, modules, network, random-seed, remount, resolved,
sysctl, timesync, tmpfiles, udev, update, and user-session), and **rsyslog**.
An AVC record explicitly marked permissive=1 is outside the enforcing scope.
Records without permissive=1 are evaluated; missing process identity is a
FAIL because the suite cannot determine whether the record belongs to a
platform service.

## Requirements

- Run on the DUT with the testkit Runner directory and shared utilities.
- SELinux mode must be detectable as enforcing.
- The shared scan_dmesg_errors helper must capture a non-empty kernel log
  through dmesg or, when dmesg is unavailable or empty, journalctl.
- The suite directory must be writable for the result and evidence files.

When SELinux status is unavailable or not enforcing, the result is SKIP.
Unavailable or empty kernel-log evidence is FAIL so an empty capture cannot
produce a false PASS.

## Run

From the repository root:

    cd Runner/suites/System/check_avc_denial_platform_services
    ./run.sh

The LAVA definition is
**check_avc_denial_platform_services.yaml**.

## Results and evidence

The result is written to **check_avc_denial_platform_services.res**. Unique run
artifacts are created under
**results/check_avc_denial_platform_services/**. Each run retains the kernel
snapshot, the shared helper diagnostics, and the AVC records selected for
review.

- PASS means the captured kernel log had no enforcing AVC denial for a listed
  platform process.
- FAIL means a matching denial was found or the test could not reliably
  inspect the evidence.
- SKIP means SELinux was unavailable or was not enforcing.
