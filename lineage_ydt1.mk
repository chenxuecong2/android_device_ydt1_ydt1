#
# Copyright (C) 2026 The LineageOS Project
#
# SPDX-License-Identifier: Apache-2.0
#

$(call inherit-product, $(SRC_TARGET_DIR)/product/core_64_bit.mk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/languages_full.mk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/aosp_base_telephony.mk)
$(call inherit-product, device/ydt1/ydt1/device.mk)
# adb must be usable without on-screen authorisation while the touchscreen is still
# broken. This has to be set BEFORE vendor/lineage/config/common_full_phone.mk is
# inherited, because that file decides ro.adb.secure from it (and ro.* props are
# write-once from prop.default, so a build.prop override would be ignored).
# Turn this off before shipping anything to anyone else.
WITH_ADB_INSECURE := true

$(call inherit-product, vendor/lineage/config/common_full_phone.mk)

PRODUCT_NAME := lineage_ydt1
PRODUCT_DEVICE := ydt1
PRODUCT_BRAND := ydt1
PRODUCT_MODEL := ydt1
PRODUCT_MANUFACTURER := ydt1

# The vendor snapshot ships platform-named impls (gralloc.mt6761.so,
# thermal.mt6761.so, hwcomposer.mt6761.so, ...). Android's generic HIDL
# wrappers below dlopen exactly those, so they must be built from source:
# android.hardware.cas@1.0-service is deliberately NOT built: the 1.0 and 1.2
# cas modules each install their own vintf fragment, and VINTF refuses two
# fragments declaring the same HAL (interface+instance), so the whole device
# manifest fails to parse and hwservicemanager cannot resolve ANY HAL entry
# (audio, gatekeeper, light ...). Only the 1.2 module is kept. CAS is
# pay-TV conditional access and unused on a phone.
#
# exception: the composer service is NOT built here. Soong builds it 64-bit
# (no compile_multilib), and the 64-bit hwcomposer.mt6761.so needs a 64-bit
# libui_ext.so that does not exist in the vendor snapshot, so the service
# falls back to the framebuffer adapter and SIGSEGVs. The 32-bit chain is
# complete, so the vendor's 32-bit prebuilt service is used instead.
#
# same story for gatekeeper: soong builds android.hardware.gatekeeper@1.0-service
# 64-bit, so it resolves its legacy module from /vendor/lib64/hw, where no
# 64-bit libSoftGatekeeper.so exists. Gatekeeper.cpp:39 then hits
# LOG_ALWAYS_FATAL("Unable to open GateKeeper HAL") and SIGABRTs every 10 s.
# That loop alone fills tombstoned's 50-slot buffer in ~8 minutes and destroys
# every other process's crash evidence, so it must not be left running. The
# vendor's 32-bit prebuilt finds /vendor/lib/hw/gatekeeper.default.so and works.
#
# the vendor's own copies of these generic names would collide with soong's
# install rules for the same paths under /vendor.
#
# android.hardware.bluetooth.a2dp@1.0-impl.mock: MTK's audio HAL service also
# registers IBluetoothAudioOffload and SIGSEGVs when the passthrough impl is
# absent (the vendor snapshot never shipped one - it is normally vendor-provided
# and AOSP only has this mock). The mock exports
# HIDL_FETCH_IBluetoothAudioOffload and its methods are no-ops, which is enough
# to let registration succeed. Bluetooth audio offload is unused on this device.
# Its install name keeps the "-impl" prefix, so the passthrough lookup finds it.
#
# android.hardware.audio.service: AOSP's audio HAL service replaces MTK's
# android.hardware.audio@4.0-service-mediatek. The MTK one finishes all four of
# its registration steps on Android 11 and then SIGSEGVs, and it calls
# prctl(PR_SET_DUMPABLE, 0) so debuggerd can never dump it - tombstones stay
# useless as evidence. It also cost us three separate ABI fights
# (effect impl HidlUtils namespace, soundtrigger@2.1 impl, a2dp offload impl).
# AOSP's service is compile_multilib 32 and registers exactly the same four
# interfaces (audio@6.0/5.0/4.0/2.0::IDevicesFactory and
# audio.effect@6.0/5.0/4.0/2.0::IEffectsFactory) from Android 11-native code,
# while MTK's actual driver audio.primary.mt6761.so is still the one it loads.
PRODUCT_PACKAGES += \
    android.hardware.audio.service \
    android.hardware.audio@4.0-impl \
    android.hardware.audio.effect@4.0-impl \
    android.hardware.audio.common@4.0-util \
    android.hardware.audio.common-util \
    audio.stub.default \
    android.hardware.bluetooth.a2dp@1.0-impl.mock \
    android.hardware.gatekeeper@1.0-impl \
    android.hardware.graphics.allocator@2.0-impl \
    vndservicemanager \
    android.hardware.graphics.composer@2.1-service \
    android.hardware.graphics.mapper@2.0-impl \
    android.hardware.health@2.0-service \
    android.hardware.media.omx@1.0-service \
    android.hardware.memtrack@1.0-impl \
    android.hardware.renderscript@1.0-impl \
    android.hardware.thermal@1.0-impl \
    android.hardware.vibrator@1.0-impl

# external/chromium-webview ships its APKs as git-lfs pointers, and this host
# has no git-lfs, so the prebuilt is a 133-byte text file that veridex rejects.
# Drop it until a real WebView APK is supplied (the stock one can be pulled out
# of the device's system image).
PRODUCT_PACKAGES := $(filter-out webview,$(PRODUCT_PACKAGES))

# com.android.bluetooth aborts on this device (Fatal signal 6 on an HwBinder
# thread) because the Android 11 Bluetooth stack cannot drive the Android 9 MTK
# Bluetooth HAL. That alone would be survivable, but it is fatal to *boot*:
#   Fatal signal 6 ... pid (droid.bluetooth)
#   -> am_crash com.android.bluetooth (Native crash, Aborted)
#   -> PackageWatchdog sees the package failure
#   -> RescuePartyObserver.mayObservePackage -> PackageManagerService.getModuleInfo
#   -> IllegalStateException: Call to getModuleInfo before metadata loaded
#   -> system_server dies, restarts, reaches "FinishBooting" again, and repeats.
# The boot animation therefore never stops. Bluetooth is deferred on this port
# anyway (see the Wi-Fi/BT notes), so drop the app from the build.
