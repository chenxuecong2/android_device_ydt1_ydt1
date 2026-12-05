#
# Copyright (C) 2026 The LineageOS Project
#
# SPDX-License-Identifier: Apache-2.0
#

DEVICE_PATH := device/ydt1/ydt1

# Vendor blobs: the donor vendor partition snapshot
$(call inherit-product-if-exists, vendor/ydt1/ydt1/ydt1-vendor.mk)

PRODUCT_SEPOLICY_SPLIT := true

# adb has to work over USB from the first boot: it is the only way to inspect
# touch, display and battery without going through TWRP. Three things were in the
# way and are fixed here / in init.usb.rc / in init.mt6761.usb.rc:
#   - persist.sys.usb.config was "none", so sys.usb.config never contained adb
#   - ro.adb.secure=1 asks for on-screen authorisation, and touch does not work yet
#     (handled by WITH_ADB_INSECURE in BoardConfig.mk; ro.* props are write-once,
#      so overriding them from build.prop has no effect)
#   - nothing started adbd for the configfs=1 "adb"/"mtp,adb" compositions
# Set ro.adb.secure back to 1 before shipping anything.
PRODUCT_PROPERTY_OVERRIDES += \
    persist.sys.usb.config=mtp,adb

# The vendor partition is target-level 3 (VNDK 28); ship the 28 snapshot
PRODUCT_EXTRA_VNDK_VERSIONS := 28

# VINTF metadata has to go through the build system, not PRODUCT_COPY_FILES.
# The manifest stays at target-level 3 so the framework validates it against
# compatibility_matrix.3.xml, which is the matrix that matches this vendor
# (allocator 2.0 / composer 2.1 / mapper 2.0 / gatekeeper 1.0 / keymaster 3.0).
DEVICE_MANIFEST_FILE := $(DEVICE_PATH)/manifest.xml
DEVICE_MATRIX_FILE := $(DEVICE_PATH)/compatibility_matrix.xml

PRODUCT_PACKAGES += \
    vendor_sepolicy.cil \
    libtinyxml \
    mtk-kpd.kl \
    framework-res__auto_generated_rro \
    ImsFrameworkOverlay \
    ArchimedesVoiceCapable \
    DisplayCutoutEmulationCornerOverlay \
    DisplayCutoutEmulationDoubleOverlay \
    DisplayCutoutEmulationTallOverlay

# Android 11 folded libhidltransport/libhwbinder into libhidlbase and kept them only
# as empty vendor stubs, but every prebuilt MTK HAL binary from this target-level-3
# vendor still lists them in DT_NEEDED (composer, gatekeeper, keymaster, audio,
# merged_hal_service, light, sensors). Without them the linker fails before main()
# and init restart-loops those services. Verified that none of those binaries needs a
# symbol exported only by the Android 9 implementations, so the stubs are enough.
# The prebuilt composer 2.1 implementation needs the HWC2-on-HWC1/FB adapters.
# They are AOSP modules (hardware/interfaces/graphics/composer/2.1/utils/*) and
# nothing in this tree pulls them in, because the composer service itself comes
# from the vendor blobs rather than from the source module that depends on them.
PRODUCT_PACKAGES += \
    libhwc2on1adapter \
    libhwc2onfbadapter

PRODUCT_PACKAGES += \
    libhidltransport.vendor \
    libhwbinder.vendor

# MTK's prebuilt libladder.so was built against the Android 9 unwindstack, whose
# unwindstack::Maps had an out-of-line destructor. Android 11 defines it inline, so
# the symbol vanished and libladder fails to load with
#   cannot locate symbol "_ZN11unwindstack4MapsD2Ev" referenced by libladder.so
# which takes down the PowerVR EGL chain
#   libEGL_mtk -> libIMGegl -> libsrv_um -> libladder -> libunwindstack
# and makes surfaceflinger abort with "couldn't find an OpenGL ES implementation".
# Ship the VNDK 28 (Android 9) library in /vendor, the same way the reference
# device trees pull old VNDK libraries next to the prebuilt blobs. libladder is the
# only vendor consumer of libunwindstack; the platform copy is unaffected.
# The vendor's 32-bit audio HAL implementation needs the Android 9 HIDL interface
# libraries; AOSP only ships the 64-bit ones on the platform side, and the
# ".vendor" module variants do not install here, so take the VNDK 28 prebuilts.
VNDK28 := prebuilts/vndk/v28/arm64
PRODUCT_COPY_FILES += \
    $(VNDK28)/arch-arm64-armv8-a/shared/vndk-sp/libunwindstack.so:$(TARGET_COPY_OUT_VENDOR)/lib64/libunwindstack.so \
    $(VNDK28)/arch-arm-armv8-a/shared/vndk-sp/libunwindstack.so:$(TARGET_COPY_OUT_VENDOR)/lib/libunwindstack.so \
    $(VNDK28)/arch-arm-armv8-a/shared/vndk-core/android.hardware.audio@4.0.so:$(TARGET_COPY_OUT_VENDOR)/lib/android.hardware.audio@4.0.so \
    $(VNDK28)/arch-arm-armv8-a/shared/vndk-core/android.hardware.audio.common@4.0.so:$(TARGET_COPY_OUT_VENDOR)/lib/android.hardware.audio.common@4.0.so

# HALs and libraries that ydt1-vendor.mk declares but never installs. They map
# straight onto the observed boot failures: without keymaster the keystore aborts
# with "no viable keymaster device found", and without libtinycompress/libnbaio_mono
# the prebuilt audio HAL is missing compress_*/profile_* symbols and audioserver
# segfaults. Where AOSP has the module we build it from source (the reference
# device trees do the same) so it links against the A11 platform instead of the
# Android 9 stubs; the rest are copied from the vendor snapshot.
# libtinycompress comes from the blob: external/tinycompress declares
# generated_kernel_headers, which needs the full kernel tree under kernel/ydt1/ydt1.
PRODUCT_PACKAGES += \
    android.hardware.configstore@1.1-service \
    android.hardware.keymaster@3.0-impl \
    android.hardware.keymaster@3.0-service \
    libkeystore-engine-wifi-hidl \
    libkeystore-wifi-hidl \
    libsensorndkbridge \
    libnbaio_mono \
    libalsautils \
    audio_policy.stub \
    audio.usb.default \
    audio.r_submix.default \
    libdrm-mtk-64 \
    libdrm-mtk-32 \
    android.hardware.audio.effect@4.0-v28 \
    android.hardware.soundtrigger@2.1-v28 \
    android.hardware.gatekeeper@1.0-v28 \
    android.hardware.health@2.0-v28 \
    android.hardware.usb@1.0-v28 \
    android.hardware.usb@1.1-v28 \
    libfmq-v28 \
    libtinycompress-mtk \
    libandroidicu-art \
    libicuuc-art \
    libicui18n-art \
    android.hardware.soundtrigger@2.0-v28 \
    android.hardware.health@1.0-v28 \
    libminijail-v28 \
    libnl-v28 \
    libhwminijail

# first-stage mount config; the /vendor copy is the one second-stage init reads
PRODUCT_COPY_FILES += \
    $(DEVICE_PATH)/fstab.mt6761:$(TARGET_COPY_OUT_RAMDISK)/fstab.mt6761 \
    $(DEVICE_PATH)/fstab.mt6761:$(TARGET_COPY_OUT_VENDOR)/etc/fstab.mt6761 \
    $(DEVICE_PATH)/fstab.mt6761:system/etc/recovery.fstab
