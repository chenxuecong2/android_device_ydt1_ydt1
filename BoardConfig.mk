#
# Copyright (C) 2026 The LineageOS Project
#
# SPDX-License-Identifier: Apache-2.0
#

DEVICE_PATH := device/ydt1/ydt1

# Architecture
TARGET_ARCH := arm64
TARGET_ARCH_VARIANT := armv8-a
TARGET_CPU_ABI := arm64-v8a
TARGET_CPU_VARIANT := cortex-a53
TARGET_CPU_VARIANT_RUNTIME := cortex-a53

TARGET_2ND_ARCH := arm
TARGET_2ND_ARCH_VARIANT := armv8-a
TARGET_2ND_CPU_ABI := armeabi-v7a
TARGET_2ND_CPU_ABI2 := armeabi
TARGET_2ND_CPU_VARIANT := cortex-a53
TARGET_2ND_CPU_VARIANT_RUNTIME := cortex-a53

TARGET_SUPPORTS_64_BIT_APPS := true
TARGET_USES_64_BIT_BINDER := true

# Platform
TARGET_BOARD_PLATFORM := mt6761
TARGET_BOOTLOADER_BOARD_NAME := phd162_hd_e47
TARGET_NO_BOOTLOADER := true

# Kernel: prebuilt from ~/android_kernel_mediatek_mt6761-62-4.9 . The image we
# actually flash is repacked separately (MTK dt_table semantics), but the build
# still needs a kernel to produce boot.img and the dexpreopt/hiddenapi inputs.
TARGET_PREBUILT_KERNEL := /home/cxc/android_kernel_mediatek_mt6761-62-4.9/arch/arm64/boot/Image.gz
BOARD_KERNEL_IMAGE_NAME := Image.gz
TARGET_FORCE_PREBUILT_KERNEL := true
BOARD_KERNEL_CMDLINE := bootopt=64S3,32S1,32S1 buildvariant=user
BOARD_KERNEL_BASE := 0x40000000
BOARD_KERNEL_PAGESIZE := 2048
BOARD_RAMDISK_OFFSET := 0x11b00000
BOARD_KERNEL_TAGS_OFFSET := 0x07880000
BOARD_BOOTIMG_HEADER_VERSION := 1
BOARD_MKBOOTIMG_ARGS += --header_version $(BOARD_BOOTIMG_HEADER_VERSION)
BOARD_BOOTIMAGE_PARTITION_SIZE := 33554432
BOARD_RECOVERYIMAGE_PARTITION_SIZE := 33554432
BOARD_DTBOIMG_PARTITION_SIZE := 8388608

# Dynamic partitions, A-only
BOARD_SUPER_PARTITION_SIZE := 2303740928
BOARD_SUPER_PARTITION_GROUPS := ydt1_dynamic_partitions
BOARD_YDT1_DYNAMIC_PARTITIONS_PARTITION_LIST := system vendor product
BOARD_YDT1_DYNAMIC_PARTITIONS_SIZE := 2303740928

BOARD_SYSTEMIMAGE_PARTITION_SIZE := 1503238553
BOARD_VENDORIMAGE_PARTITION_SIZE := 402653184
BOARD_PRODUCTIMAGE_PARTITION_SIZE := 134217728

BOARD_USES_METADATA_PARTITION := true
BOARD_USES_SYSTEM_EXTIMAGE := false
BOARD_BUILD_SYSTEM_ROOT_IMAGE := true

# vendor and product are real partitions on this device, not subdirectories of system
TARGET_COPY_OUT_VENDOR := vendor
TARGET_COPY_OUT_PRODUCT := product

# Filesystems
TARGET_USERIMAGES_USE_EXT4 := true
BOARD_SYSTEMIMAGE_FILE_SYSTEM_TYPE := ext4
BOARD_VENDORIMAGE_FILE_SYSTEM_TYPE := ext4
BOARD_PRODUCTIMAGE_FILE_SYSTEM_TYPE := ext4
BOARD_USERDATAIMAGE_FILE_SYSTEM_TYPE := ext4

# Preopt only the boot image and system_server: boot dex is required for the
# hiddenapi singleton, and app preopt uses a make path that is broken in this
# tree (DEX_PREOPT_CONFIG_FOR_MAKE is undefined).
WITH_DEXPREOPT := true
WITH_DEXPREOPT_BOOT_IMG_AND_SYSTEM_SERVER_ONLY := true

# Verified boot is disabled on this device
BOARD_AVB_ENABLE := false

# VNDK: the system is current (30), the vendor partition is target-level 3
BOARD_VNDK_VERSION := current

# Vendor policy is built from source; VNDK-28 compatibility comes from
# PRODUCT_EXTRA_VNDK_VERSIONS, not from BOARD_SEPOLICY_VERS
BOARD_VENDOR_SEPOLICY_DIRS += $(DEVICE_PATH)/sepolicy/vendor

# Properties
TARGET_SYSTEM_PROP := $(DEVICE_PATH)/system.prop
BOARD_PROPERTY_OVERRIDES_SPLIT_ENABLED := true
TARGET_VENDOR_PROP := $(DEVICE_PATH)/vendor.prop

# Recovery
TARGET_RECOVERY_FSTAB := $(DEVICE_PATH)/fstab.mt6761
TARGET_RECOVERY_PIXEL_FORMAT := ABGR_8888
BOARD_HAS_NO_SELECT_BUTTON := true
