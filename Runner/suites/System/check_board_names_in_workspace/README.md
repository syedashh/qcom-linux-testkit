<!-- Copyright (c) Qualcomm Technologies, Inc. and/or its subsidiaries. -->
<!-- SPDX-License-Identifier: BSD-3-Clause -->

# check_board_names_in_workspace

Checks that the DUT hostname-derived machine configuration exists in a selected
local workspace and in the public qualcomm-linux/meta-qcom GitHub repository.
The test does not use adb or change device state.

## Configuration and requirements

Set MACHINE_CONF_DIR to the local directory containing machine configuration
files, usually the layer's conf/machine directory. The runner has no
machine-specific default path. If no workspace is selected, the result is
SKIP. If a selected directory exists but the board file is missing, the result
is FAIL.

The test also requires uname, curl, working HTTPS access to the GitHub API,
valid system time, and CA certificates. Curl uses normal certificate
verification; certificate checks are not disabled. The current GitHub lookup
uses repository qualcomm-linux/meta-qcom, branch master.

## Run

From the repository root:

    cd Runner/suites/System/check_board_names_in_workspace
    MACHINE_CONF_DIR=/path/to/meta-qcom/conf/machine ./run.sh

For LAVA, set the MACHINE_CONF_DIR parameter in
check_board_names_in_workspace.yaml.

## Results

The runner writes check_board_names_in_workspace.res beside the script.

- PASS means the file named from uname -n exists locally and returns HTTP 200
  from the GitHub API.
- FAIL means the configured workspace, local board file, or GitHub request
  failed validation.
- SKIP means no local workspace path was configured.
