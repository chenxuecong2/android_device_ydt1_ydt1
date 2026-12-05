# LineageOS 18.1 device tree for ydt1

Device tree for the **ydt1** Android study tablet, built against LineageOS 18.1.

- SoC: MediaTek MT6761 / MT6762, reference board `k61v1_64_bsp`
- CPU: arm64, Cortex-A53, with a 32-bit secondary ABI
- Display: ST7703 720x1280 DSI panel, 320 dpi
- Partitions: A-only, dynamic partitions (`system`, `vendor`, `product`), system-as-root
- Vendor image target level 3; system VNDK `current` (Android 11)

Two companion repositories are required:

| Repository | Branch | Contents |
| --- | --- | --- |
| `android_kernel_ydt1_ydt1` | `master` | Linux 4.9.117 kernel and `ydt1_defconfig` |
| `android_vendor_ydt1_ydt1` | `lineage-18.1` | vendor blobs and the generated `ydt1-vendor.mk` |

## Setup

Add a local manifest to a LineageOS 18.1 tree:

```sh
mkdir -p .repo/local_manifests
```

```xml
<!-- .repo/local_manifests/ydt1.xml -->
<?xml version="1.0" encoding="UTF-8"?>
<manifest>
  <project name="chenxuecong2/android_device_ydt1_ydt1"
           path="device/ydt1/ydt1"
           revision="lineage-18.1" />
  <project name="chenxuecong2/android_vendor_ydt1_ydt1"
           path="vendor/ydt1/ydt1"
           revision="lineage-18.1" />
  <project name="chenxuecong2/android_kernel_ydt1_ydt1"
           path="kernel/ydt1/ydt1"
           revision="master" />
</manifest>
```

Then sync only the projects that are needed:

```sh
repo sync -c -j8 --force-sync device/ydt1/ydt1 vendor/ydt1/ydt1 kernel/ydt1/ydt1
```

## Building

The kernel is consumed as a prebuilt `Image.gz`, so build it first:

```sh
cd kernel/ydt1/ydt1
make ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- ydt1_defconfig
make ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- -j"$(nproc)" Image.gz
```

`BoardConfig.mk` points `TARGET_PREBUILT_KERNEL` at the path used on the machine
this tree was developed on. On any other machine, override it rather than editing
the file:

```sh
source build/envsetup.sh
breakfast ydt1
mka bacon TARGET_PREBUILT_KERNEL=/path/to/kernel/ydt1/ydt1/arch/arm64/boot/Image.gz
```

The image that gets flashed is repacked separately for MTK `dt_table` semantics;
boot.img from the build is an intermediate.

To regenerate the blob makefiles from the vendor repository:

```sh
./vendor/ydt1/ydt1/scripts/setup-makefiles.sh
```

## Notes

The makefiles carry the reasoning for each workaround next to the code that needs
it; read them before changing anything here. The short version:

- `lineage_ydt1.mk` — which HIDL services are built from source and which fall
  back to the vendor's 32-bit prebuilts, why the CAS 1.0 module is not built, and
  why the AOSP audio HAL replaces MTK's.
- `device.mk` — VNDK 28 prebuilts for the target-level-3 vendor image, the
  `libladder.so` unwindstack mismatch, and the audio HAL symbol gaps.
- `BoardConfig.mk` — kernel offsets and dynamic partition sizing.

Two behaviours worth knowing about:

- `WITH_ADB_INSECURE := true` is set so that adb works without on-screen
  authorisation. Turn it off before shipping a build to anyone else.
- `webview` is filtered out of `PRODUCT_PACKAGES`: `external/chromium-webview`
  ships its APKs as git-lfs pointers, and veridex rejects the resulting 133-byte
  stub. Supply a real WebView APK to get it back.

## License

Apache-2.0, as declared in the file headers. The vendor blobs pulled in by the
companion vendor repository keep their original copyright and license terms.
