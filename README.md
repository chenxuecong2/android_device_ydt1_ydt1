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

## Touchscreen: what must never be changed

**The GT1151 touch panel is dead, and software cannot bring it back.** An earlier
bring-up enabled the driver's firmware reflash path, and the IC stopped answering
on i2c-0 at 0x5d. No build from this tree has working touch, including the
artifacts published in Releases.

This section exists because that damage was self-inflicted. Treat the table as
hard rules.

| # | Never do this | Why |
| - | --- | --- |
| 1 | Never set `CONFIG_GTP_REQUEST_FW_UPDATE=y` | This is the path that killed the panel. It reflashes the IC on every boot, and the flash-download/reset sequence does not hold on this hardware. |
| 2 | Never set `CONFIG_GTP_DRIVER_SEND_CFG=y` | Stock never writes config into the IC. The `=y` that was carried here came with a `config17` belonging to a different project. |
| 3 | Never build with `k61v1_64_bsp_defconfig` | It selects `CONFIG_CUSTOM_KERNEL_LCM="nt35521_hd_dsi_vdo_truly_rt5081"`, so the panel goes black. Use `ydt1_defconfig`. |
| 4 | Never switch to a self-built dtbo | Our `k61v1_64_bsp.dts` `&touch` node has no `vtouch-supply` and no `cap_touch@5d` node under i2c0, so the driver never binds. Keep the stock dtbo partition. |
| 5 | Never add late i2c retries or polling for the panel | Any i2c retry roughly 25 s into boot trips the MTK watchdog and reboots the device. |
| 6 | Never trust the driver's success message | `gt1x_burn_subsystem` printed `Update firmware succeefully!` while leaving the IC dead. |

### Why the panel died

1. With `CONFIG_GTP_REQUEST_FW_UPDATE` enabled, `gt1x_auto_update` ran on every
   boot: 15 blocks written through `gt1x_burn_subsystem` ->
   `gt1x_run_ss51_isp` -> `__gt1x_hold_ss51_dsp_20`, which suspends the IC's own
   CPU while the flash is rewritten. After the post-burn reset the IC never
   acknowledged again.
2. The firmware content was not the problem: `gt1151_default_firmware2.img` is
   byte-identical to the stock `super.bin` image at offset 4,346,744,832. The
   download and reset *sequence* is what this IC does not tolerate.
3. The trigger is a bug in Goodix's own driver: `gt1x_update_judge()` reads
   `0x41E4`, and when all three reads fail it evaluates an **uninitialised**
   `reg_val != 0xBE`, so it forces a reflash on every boot.

### How it was proven to be hardware, not this tree

1. **The stock kernel fails identically.** `twrp9.img` carries the stock ydt1
   `4.9.190+` arm32 kernel (kernel_size 8747682, byte-identical to `boot.bin`);
   booting it gives `GTP_REG_HW_INFO : 00000000`, NAK on every access,
   `add error touch panel driver`, `no touch driver is loaded!!`.
2. **A real PMIC-level power cycle does not recover it.** `adb shell reboot -p`,
   confirmed gone from the host's `lsusb`, then power on: same result.
3. **Runtime probing does not recover it.** With `/proc/wdk` widened to
   `2 5 30 0 1` (tolerates 100 failed reads without resetting), 20 power cycles
   plus 100 register reads produced 0 successes.

That rules out our kernel configuration, dts/dtbo, power sequencing and a
watchdog-induced hang.

### Probe timing

- The GT1151 does not answer during the first 2-8 s after boot.
- `gt1x_init()` retries 5 times, leaves `tpd_load_status` at 0, and
  `tpd_local_init` then calls `i2c_del_driver()`, unhooking the driver for the
  rest of that boot.
- Extending the retries does not help and actively hurts: iterations with 8 power
  cycle rounds and with long retries ended in boot loops, while iterations that
  only probed within ~22 s were stable.

### Watchdog

MTK's watchdog is a per-CPU vote: one `wdtk-N` thread per CPU, `SCHED_FIFO` 99,
20 s period, 30 s timeout, one missed vote resets the device. LK then reports
`[pmic_check_rst] AP Watchdog`. Late i2c failure storms, whose failure path dumps
controller state, are enough to starve a CPU of its vote. If the device reboots
"for no reason" about 25 s after boot, look there first; `/proc/wdk` can be
widened at runtime with `echo "2 5 30 0 1" > /proc/wdk`.

### What must stay byte-identical to stock

Compared against the decompressed stock arm32 kernel, everything other than the
two options above already matches, and must keep matching:

- `cap_touch@5d` on i2c-0, 400 kHz, open-drain
- `ctp_pins_eint_as_int` on GPIO0 with `bias-disable`
- reset on GPIO174
- `vldo28` at 2.8-3.0 V
- chip probe array `{0x02, 0x08, 0x90, 0x00}` and the retry count/delays

The archimedes donor is not a reference for touch: it uses
`CONFIG_TOUCHSCREEN_MTK_FOCALTECH_TS` with a 480p panel, which is different
hardware from this 720p panel plus Goodix GT1151.

### Recovery path

Re-seat the display/touch flex. The boot partition holds TWRP with the stock
kernel, so no flashing is needed: boot into TWRP and read the probe result.

- `GTP_REG_HW_INFO : 00900802` plus `Chip Type: GT1X` -> the flex was the
  problem and the panel is alive.
- Still all `00000000` -> the flex is ruled out; the IC firmware area or the chip
  itself is dead. Replace the touch module, or reflash it with Goodix tooling.

### Where this lives in the kernel tree

| Path | Role |
| --- | --- |
| `drivers/input/touchscreen/mediatek/GT1151/gt1x_tpd.c` | probe, `tpd_load_status`, driver unhook |
| `drivers/input/touchscreen/mediatek/GT1151/gt1x_generic.c` | config write, `gt1x_update_judge()` |
| `drivers/input/touchscreen/mediatek/GT1151/gt1x_update.c` | `gt1x_auto_update`, `gt1x_burn_subsystem` |
| `drivers/misc/mediatek/lcm/st7703_dsi_hd/st7703_dsi_hd.c` | panel driver, `lcm_resume()` |
| `arch/arm64/configs/ydt1_defconfig` | the two `GTP_*` options must stay off here |

A related panel lesson from the same bring-up: `lcm_resume()` used to replay all
21 init commands, but `primary_display.c` calls it after the DSI link has already
switched to video mode, where `DSI_set_cmdq_V2` writes a single slot and does not
wait for transmission, so the commands overwrote each other and left the panel
half-initialised, which showed up as garbage on screen after off/on. It now sends
only the wake sequence: `0x11` -> 120 ms -> `0x29`.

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
