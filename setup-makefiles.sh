#!/bin/bash
#
# Copyright (C) 2026 The LineageOS Project
#
# SPDX-License-Identifier: Apache-2.0
#
# The makefiles that expose the blobs are generated inside the vendor
# repository; this wrapper keeps the usual device-tree entry point working.

set -e

VENDOR_REPO=vendor/ydt1/ydt1

if [ ! -d "$VENDOR_REPO" ]; then
    echo "error: $VENDOR_REPO is missing" >&2
    exit 1
fi

"$VENDOR_REPO/scripts/setup-makefiles.sh" "$@"
