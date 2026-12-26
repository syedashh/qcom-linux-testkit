<!-- Copyright (c) Qualcomm Technologies, Inc. and/or its subsidiaries. -->
<!-- SPDX-License-Identifier: BSD-3-Clause -->

# Check_Device_in_enforcing_mode

Checks whether SELinux is available and running in enforcing mode on the DUT.
The test does not change SELinux state.

## How it checks

The runner prefers the current mode reported by **sestatus**, then
**getenforce**, then the SELinux filesystem value at
**/sys/fs/selinux/enforce**.

## Requirements

- Run on the DUT with the testkit Runner directory and shared utilities.
- The suite directory must be writable for the result file.
- SELinux tools or a mounted SELinux filesystem are needed for a PASS or FAIL.

If no SELinux mode source is available, the result is SKIP. If a mode source is
available but reports a value other than enforcing, the result is FAIL.

## Run

From the repository root:

    cd Runner/suites/System/Check_Device_in_enforcing_mode
    ./run.sh

The LAVA definition is **Check_Device_in_enforcing_mode.yaml**.

## Results

The runner writes **Check_Device_in_enforcing_mode.res** beside the script.

- PASS means the detected mode is enforcing.
- FAIL means the mode is not enforcing or the available status source could
  not provide a valid mode.
- SKIP means the image does not expose SELinux status.
