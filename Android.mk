#
# Copyright (C) 2026 The LineageOS Project
#
# SPDX-License-Identifier: Apache-2.0
#

LOCAL_PATH := $(call my-dir)

include $(CLEAR_VARS)
LOCAL_MODULE := mtk-kpd.kl
LOCAL_MODULE_TAGS := optional
LOCAL_MODULE_CLASS := ETC
LOCAL_MODULE_PATH := $(TARGET_OUT)/usr/keylayout
LOCAL_SRC_FILES := keylayout/mtk-kpd.kl
include $(BUILD_PREBUILT)

# android.hardware.gatekeeper@1.0-impl looks the module up as gatekeeper.default.so,
# but the vendor snapshot only carries libSoftGatekeeper.so (the symlink was lost
# when the blobs were pulled out of the factory system image).
# The symlink is 32-bit only because libSoftGatekeeper.so is 32-bit. Note this does
# NOT make gatekeeper work: android.hardware.gatekeeper@1.0-service builds 64-bit
# and resolves its module from /vendor/lib64/hw, where no 64-bit copy exists, so it
# LOG_ALWAYS_FATALs. The service is therefore disabled in
# proprietary/etc/init/android.hardware.gatekeeper@1.0-service.rc; this link is kept
# only so a future 32-bit service build would find it.
GATEKEEPER_LINK := $(TARGET_OUT_VENDOR)/lib/hw/gatekeeper.default.so

$(GATEKEEPER_LINK):
	@mkdir -p $(dir $@)
	ln -sf libSoftGatekeeper.so $@

ALL_DEFAULT_INSTALLED_MODULES += $(GATEKEEPER_LINK)

# The whole graphics chain dies without MTK's libdrm.so:
#   gralloc.mt6761.so: library "libdrm.so" not found
#   -> eglInitialize failed
#   -> GLESRenderEngine::create LOG_ALWAYS_FATAL
#   -> surfaceflinger SIGABRT
# It is MTK's own DRM display wrapper, not mesa's libdrm, so the AOSP module is not
# a substitute. That AOSP module also owns the install path, so the blob is
# installed under a different stem and exposed through a symlink created by
# LOCAL_POST_INSTALL_CMD (a side effect, which keeps kati from seeing two rules for
# the same target).

include $(CLEAR_VARS)
LOCAL_MODULE := libdrm-mtk-64
LOCAL_MODULE_CLASS := SHARED_LIBRARIES
LOCAL_MODULE_STEM := libdrm-mtk.so
LOCAL_CHECK_ELF_FILES := false
LOCAL_MODULE_PATH := $(TARGET_OUT_VENDOR)/lib64
LOCAL_SRC_FILES := ../../../vendor/ydt1/ydt1/proprietary/lib64/libdrm.so
LOCAL_POST_INSTALL_CMD := ln -sf libdrm-mtk.so $(TARGET_OUT_VENDOR)/lib64/libdrm.so
include $(BUILD_PREBUILT)

include $(CLEAR_VARS)
LOCAL_MODULE := libdrm-mtk-32
LOCAL_MODULE_CLASS := SHARED_LIBRARIES
LOCAL_MODULE_STEM := libdrm-mtk.so
LOCAL_CHECK_ELF_FILES := false
LOCAL_MODULE_PATH := $(TARGET_OUT_VENDOR)/lib
LOCAL_SRC_FILES := ../../../vendor/ydt1/ydt1/proprietary/lib/libdrm.so
LOCAL_POST_INSTALL_CMD := ln -sf libdrm-mtk.so $(TARGET_OUT_VENDOR)/lib/libdrm.so
include $(BUILD_PREBUILT)

# The audio HAL service is now AOSP's android.hardware.audio.service (see
# lineage_ydt1.mk). That is an Android 11 binary, so the audio "common" helper
# libraries must be the Android 11 modules, not the Android 9 VNDK snapshot:
# Android 11 moved HidlUtils into a nested "implementation" namespace and the
# AOSP service links against that spelling. Those modules own these install
# paths and are listed in PRODUCT_PACKAGES, so nothing is shipped from here.
# (The unversioned android.hardware.audio.common-util is pulled in the same way.)

# The whole audio stack is now Android 11-native (see lineage_ydt1.mk), so
# nothing is shipped from the Android 9 VNDK here: the AOSP modules own these
# install paths. In particular libmedia_helper must come from /system/lib,
# because a /vendor/lib copy would win inside the vendor namespace and the
# Android 11 impl needs symbols the Android 9 copy does not export.

# MTK's own HIDL audio service (android.hardware.audio@4.0-service-mediatek) is
# no longer installed: it SIGSEGVs on Android 11 after finishing its four
# registration steps, and it makes /data/tombstones useless as evidence because
# it calls prctl(PR_SET_DUMPABLE, 0) ("audiohalservice set dumpable fail" in its
# strings), so debuggerd can never dump it. AOSP's android.hardware.audio.service
# replaces that glue while keeping MTK's real driver, audio.primary.mt6761.so.

# Nothing generates /system/etc/ld.config.txt and linkerconfig never runs on this
# device, so the linker stays on bionic's flat fallback list
#   kDefaultLdPaths = { /system/lib, /odm/lib, /vendor/lib }
# Any library that lives only inside an APEX is therefore invisible to a vendor
# process. The prebuilt MTK HALs still list a whole set of Android 9 HIDL
# interface libraries and AOSP's libxml2 drags in libandroidicu (which Android 11
# moved into the ART APEX), so ship them next to the blobs. Installed under a
# suffixed stem plus a symlink because the AOSP modules own the plain names.

VNDK28_ARM32 := ../../../prebuilts/vndk/v28/arm64/arch-arm-armv8-a/shared/vndk-core

include $(CLEAR_VARS)
LOCAL_MODULE := android.hardware.audio.effect@4.0-v28
LOCAL_MODULE_CLASS := SHARED_LIBRARIES
LOCAL_MODULE_STEM := android.hardware.audio.effect@4.0-v28.so
LOCAL_MODULE_PATH := $(TARGET_OUT_VENDOR)/lib
LOCAL_CHECK_ELF_FILES := false
LOCAL_SRC_FILES := $(VNDK28_ARM32)/android.hardware.audio.effect@4.0.so
LOCAL_POST_INSTALL_CMD := ln -sf android.hardware.audio.effect@4.0-v28.so $(TARGET_OUT_VENDOR)/lib/android.hardware.audio.effect@4.0.so
include $(BUILD_PREBUILT)

include $(CLEAR_VARS)
LOCAL_MODULE := android.hardware.soundtrigger@2.1-v28
LOCAL_MODULE_CLASS := SHARED_LIBRARIES
LOCAL_MODULE_STEM := android.hardware.soundtrigger@2.1-v28.so
LOCAL_MODULE_PATH := $(TARGET_OUT_VENDOR)/lib
LOCAL_CHECK_ELF_FILES := false
LOCAL_SRC_FILES := $(VNDK28_ARM32)/android.hardware.soundtrigger@2.1.so
LOCAL_POST_INSTALL_CMD := ln -sf android.hardware.soundtrigger@2.1-v28.so $(TARGET_OUT_VENDOR)/lib/android.hardware.soundtrigger@2.1.so
include $(BUILD_PREBUILT)

include $(CLEAR_VARS)
LOCAL_MODULE := android.hardware.gatekeeper@1.0-v28
LOCAL_MODULE_CLASS := SHARED_LIBRARIES
LOCAL_MODULE_STEM := android.hardware.gatekeeper@1.0-v28.so
LOCAL_MODULE_PATH := $(TARGET_OUT_VENDOR)/lib
LOCAL_CHECK_ELF_FILES := false
LOCAL_SRC_FILES := $(VNDK28_ARM32)/android.hardware.gatekeeper@1.0.so
LOCAL_POST_INSTALL_CMD := ln -sf android.hardware.gatekeeper@1.0-v28.so $(TARGET_OUT_VENDOR)/lib/android.hardware.gatekeeper@1.0.so
include $(BUILD_PREBUILT)

include $(CLEAR_VARS)
LOCAL_MODULE := android.hardware.health@2.0-v28
LOCAL_MODULE_CLASS := SHARED_LIBRARIES
LOCAL_MODULE_STEM := android.hardware.health@2.0-v28.so
LOCAL_MODULE_PATH := $(TARGET_OUT_VENDOR)/lib
LOCAL_CHECK_ELF_FILES := false
LOCAL_SRC_FILES := $(VNDK28_ARM32)/android.hardware.health@2.0.so
LOCAL_POST_INSTALL_CMD := ln -sf android.hardware.health@2.0-v28.so $(TARGET_OUT_VENDOR)/lib/android.hardware.health@2.0.so
include $(BUILD_PREBUILT)

include $(CLEAR_VARS)
LOCAL_MODULE := android.hardware.usb@1.0-v28
LOCAL_MODULE_CLASS := SHARED_LIBRARIES
LOCAL_MODULE_STEM := android.hardware.usb@1.0-v28.so
LOCAL_MODULE_PATH := $(TARGET_OUT_VENDOR)/lib
LOCAL_CHECK_ELF_FILES := false
LOCAL_SRC_FILES := $(VNDK28_ARM32)/android.hardware.usb@1.0.so
LOCAL_POST_INSTALL_CMD := ln -sf android.hardware.usb@1.0-v28.so $(TARGET_OUT_VENDOR)/lib/android.hardware.usb@1.0.so
include $(BUILD_PREBUILT)

include $(CLEAR_VARS)
LOCAL_MODULE := android.hardware.usb@1.1-v28
LOCAL_MODULE_CLASS := SHARED_LIBRARIES
LOCAL_MODULE_STEM := android.hardware.usb@1.1-v28.so
LOCAL_MODULE_PATH := $(TARGET_OUT_VENDOR)/lib
LOCAL_CHECK_ELF_FILES := false
LOCAL_SRC_FILES := $(VNDK28_ARM32)/android.hardware.usb@1.1.so
LOCAL_POST_INSTALL_CMD := ln -sf android.hardware.usb@1.1-v28.so $(TARGET_OUT_VENDOR)/lib/android.hardware.usb@1.1.so
include $(BUILD_PREBUILT)

include $(CLEAR_VARS)
LOCAL_MODULE := libfmq-v28
LOCAL_MODULE_CLASS := SHARED_LIBRARIES
LOCAL_MODULE_STEM := libfmq-v28.so
LOCAL_MODULE_PATH := $(TARGET_OUT_VENDOR)/lib
LOCAL_CHECK_ELF_FILES := false
LOCAL_SRC_FILES := $(VNDK28_ARM32)/libfmq.so
LOCAL_POST_INSTALL_CMD := ln -sf libfmq-v28.so $(TARGET_OUT_VENDOR)/lib/libfmq.so
include $(BUILD_PREBUILT)

# libtinycompress.so is in the blob snapshot but was never in ydt1-vendor.mk, and
# the AOSP module cannot be built here (external/tinycompress wants
# generated_kernel_headers). The MTK audio HAL dlsym()s compress_* out of it.
include $(CLEAR_VARS)
LOCAL_MODULE := libtinycompress-mtk
LOCAL_MODULE_CLASS := SHARED_LIBRARIES
LOCAL_MODULE_STEM := libtinycompress-mtk.so
LOCAL_MODULE_PATH := $(TARGET_OUT_VENDOR)/lib
LOCAL_CHECK_ELF_FILES := false
LOCAL_SRC_FILES := ../../../vendor/ydt1/ydt1/proprietary/lib/libtinycompress.so
LOCAL_POST_INSTALL_CMD := ln -sf libtinycompress-mtk.so $(TARGET_OUT_VENDOR)/lib/libtinycompress.so
include $(BUILD_PREBUILT)

# Android 11 keeps libandroidicu in the ART APEX; the flat linker path cannot see
# it, and AOSP's libxml2 (pulled in by the MTK audio HAL) needs it.
include $(CLEAR_VARS)
LOCAL_MODULE := libandroidicu-art
LOCAL_MODULE_CLASS := SHARED_LIBRARIES
LOCAL_MODULE_STEM := libandroidicu-art.so
LOCAL_MODULE_PATH := $(TARGET_OUT_VENDOR)/lib
LOCAL_CHECK_ELF_FILES := false
LOCAL_SRC_FILES := prebuilt/libandroidicu.so
LOCAL_POST_INSTALL_CMD := ln -sf libandroidicu-art.so $(TARGET_OUT_VENDOR)/lib/libandroidicu.so
include $(BUILD_PREBUILT)

include $(CLEAR_VARS)
LOCAL_MODULE := libicuuc-art
LOCAL_MODULE_CLASS := SHARED_LIBRARIES
LOCAL_MODULE_STEM := libicuuc-art.so
LOCAL_MODULE_PATH := $(TARGET_OUT_VENDOR)/lib
LOCAL_CHECK_ELF_FILES := false
LOCAL_SRC_FILES := prebuilt/libicuuc.so
LOCAL_POST_INSTALL_CMD := ln -sf libicuuc-art.so $(TARGET_OUT_VENDOR)/lib/libicuuc.so
include $(BUILD_PREBUILT)

include $(CLEAR_VARS)
LOCAL_MODULE := libicui18n-art
LOCAL_MODULE_CLASS := SHARED_LIBRARIES
LOCAL_MODULE_STEM := libicui18n-art.so
LOCAL_MODULE_PATH := $(TARGET_OUT_VENDOR)/lib
LOCAL_CHECK_ELF_FILES := false
LOCAL_SRC_FILES := prebuilt/libicui18n.so
LOCAL_POST_INSTALL_CMD := ln -sf libicui18n-art.so $(TARGET_OUT_VENDOR)/lib/libicui18n.so
include $(BUILD_PREBUILT)

include $(CLEAR_VARS)
LOCAL_MODULE := android.hardware.soundtrigger@2.0-v28
LOCAL_MODULE_CLASS := SHARED_LIBRARIES
LOCAL_MODULE_STEM := android.hardware.soundtrigger@2.0-v28.so
LOCAL_MODULE_PATH := $(TARGET_OUT_VENDOR)/lib
LOCAL_CHECK_ELF_FILES := false
LOCAL_SRC_FILES := $(VNDK28_ARM32)/android.hardware.soundtrigger@2.0.so
LOCAL_POST_INSTALL_CMD := ln -sf android.hardware.soundtrigger@2.0-v28.so $(TARGET_OUT_VENDOR)/lib/android.hardware.soundtrigger@2.0.so
include $(BUILD_PREBUILT)

include $(CLEAR_VARS)
LOCAL_MODULE := android.hardware.health@1.0-v28
LOCAL_MODULE_CLASS := SHARED_LIBRARIES
LOCAL_MODULE_STEM := android.hardware.health@1.0-v28.so
LOCAL_MODULE_PATH := $(TARGET_OUT_VENDOR)/lib
LOCAL_CHECK_ELF_FILES := false
LOCAL_SRC_FILES := $(VNDK28_ARM32)/android.hardware.health@1.0.so
LOCAL_POST_INSTALL_CMD := ln -sf android.hardware.health@1.0-v28.so $(TARGET_OUT_VENDOR)/lib/android.hardware.health@1.0.so
include $(BUILD_PREBUILT)

include $(CLEAR_VARS)
LOCAL_MODULE := libminijail-v28
LOCAL_MODULE_CLASS := SHARED_LIBRARIES
LOCAL_MODULE_STEM := libminijail-v28.so
LOCAL_MODULE_PATH := $(TARGET_OUT_VENDOR)/lib
LOCAL_CHECK_ELF_FILES := false
LOCAL_SRC_FILES := $(VNDK28_ARM32)/libminijail.so
LOCAL_POST_INSTALL_CMD := ln -sf libminijail-v28.so $(TARGET_OUT_VENDOR)/lib/libminijail.so
include $(BUILD_PREBUILT)

include $(CLEAR_VARS)
LOCAL_MODULE := libnl-v28
LOCAL_MODULE_CLASS := SHARED_LIBRARIES
LOCAL_MODULE_STEM := libnl-v28.so
LOCAL_MODULE_PATH := $(TARGET_OUT_VENDOR)/lib
LOCAL_CHECK_ELF_FILES := false
LOCAL_SRC_FILES := $(VNDK28_ARM32)/libnl.so
LOCAL_POST_INSTALL_CMD := ln -sf libnl-v28.so $(TARGET_OUT_VENDOR)/lib/libnl.so
include $(BUILD_PREBUILT)
