# Root the Realme 7 5G (RMX2111) — Android 12 F.07, Oceania/AU

A tested, end-to-end procedure for unlocking the bootloader and installing
Magisk root on a **Realme 7 5G `RMX2111` running `RMX2111_11_F.07`** (Android
12, Oceania/OCA region, 8 GB variant).

This is a **reference**, not a universal one-click tool. It was executed once,
on one physical unit, and every command and hash below was observed on that
unit. Read the risk section before you touch anything.

> **Warning — read this first**
>
> - Unlocking the bootloader **erases all user data**.
> - Patching the preloader is a **high-risk** operation. A bad write can leave
>   the phone unable to boot or reach fastboot.
> - **No BROM/test-point recovery was established on this model.** If the
>   preloader is damaged, a paid service or board-level repair may be the only
>   option.
> - After the preloader patch, fastboot is reached with
>   `adb reboot bootloader` from a **booted Android**. The stock button combo
>   for fastboot is reported to stop working. If Android will not boot, you may
>   not be able to reach fastboot.
> - The preloader download-agent (DA) button combo **was re-tested read-only
>   after the patch**: the handshake and `printgpt` succeed. A via-DA write was
>   not exercised in a recovery scenario. See [Recovery](#recovery).
> - Only use this on a phone you own. Do not distribute device dumps: they
>   contain IMEI, calibration, and other unique data.

Tested on 2026-11-27. Known-good hashes and the exact tested configuration are
in [`known-good/F.07.md`](known-good/F.07.md).

---

## Contents

1. [What this does](#what-this-does)
2. [Tested configuration](#tested-configuration)
3. [Before you start](#before-you-start)
4. [Risk and recovery](#risk-and-recovery)
5. [Tools](#tools)
6. [Step 1 — identify the phone](#step-1--identify-the-phone)
7. [Step 2 — get a preloader/DA session](#step-2--get-a-preloaderda-session)
8. [Step 3 — back up](#step-3--back-up)
9. [Step 4 — patch boot1](#step-4--patch-boot1)
10. [Step 5 — flash boot1 and verify](#step-5--flash-boot1-and-verify)
11. [Step 6 — unlock the bootloader](#step-6--unlock-the-bootloader)
12. [Step 7 — Magisk-patch and flash boot](#step-7--magisk-patch-and-flash-boot)
13. [Step 8 — finish Magisk and verify root](#step-8--finish-magisk-and-verify-root)
14. [Recovery](#recovery)
15. [Troubleshooting](#troubleshooting)
16. [Limitations](#limitations)
17. [Appendix A — manual boot patch](#appendix-a--manual-boot-patch)
18. [Credits and licenses](#credits-and-licenses)

---

## What this does

The phone's boot chain is MediaTek MT6853. On this firmware the stock
bootloader exposes **no fastboot**, and the official Realme unlock route no
longer works. The route that worked here:

1. Read the `boot1` (UFS boot region) through the OPLUS preloader's download
   agent.
2. Patch `boot1` so the fastboot lock flag is cleared, and write it back.
3. `adb reboot bootloader` now exposes real fastboot; run
   `fastboot flashing unlock` and confirm on the phone. **This wipes data.**
4. Patch the stock Android `boot` image with Magisk and flash it through
   fastboot.
5. Install the Magisk app, finish its setup, grant Shell superuser access, and
   verify `su` returns uid 0.

The Android system and all user partitions stay stock. Only `boot1` and `boot`
are modified.

---

## Tested configuration

| Item | Value |
| --- | --- |
| Model | `RMX2111` (Realme 7 5G), 8 GB |
| Build | `RMX2111_11_F.07` |
| Android | 12, security patch 2023-02-05 |
| SoC | MediaTek MT6853 / Dimensity 800U |
| Region | `ro.vendor.oplus.regionmark=OCA`, `persist.sys.oplus.region=AU` |
| Bootloader before | locked, verified boot green |
| Host | Linux, Docker, `adb`/`fastboot` |
| mtkclient | commit `f591dcffa90684ea6e6973c373dd06a8a0a5c640` + this repo's `Port.py` patch |
| Preloader patcher | [Shocked-Cat/oppo-mtk-fastboot-unlock](https://github.com/Shocked-Cat/oppo-mtk-fastboot-unlock), commit `019ebaa72d3e11164a0767ec8165ab96cf063f16` |
| DA loader | `DA_BR_MT6853.bin`, MTK AllInOne DA v3.3001, 817,218 bytes |
| Magisk | v31.1 (versionCode 31100), official APK |

If `adb shell getprop ro.build.display.id` is not exactly
`RMX2111_11_F.07`, **stop**. Do not apply this preloader patch to another
build, region, or model.

---

## Before you start

You need:

- A Linux host with `adb`, `fastboot`, `python3`, `docker`, and `lsusb`
  (`usbutils`).
- A good USB data cable and a USB 2.0 port if possible.
- About 15 GB free disk for backups (the non-userdata backup is ~10.5 GB).
- A charged phone (50 %+).
- On the phone: Developer options on, **OEM unlocking on**, USB debugging on.
- Your photos/files already backed up. Unlocking wipes the phone.

Verify the host sees the phone:

```sh
adb devices -l
adb shell getprop ro.product.model        # RMX2111
adb shell getprop ro.build.display.id     # RMX2111_11_F.07
adb shell getprop ro.boot.flash.locked    # 1 while still locked
```

Keep the screen unlocked and accept the USB-debugging prompt.

> **Do not** start an OTA update after this procedure. An OTA can overwrite the
> patched preloader and may remove your fastboot path.

---

## Risk and recovery

Read this twice.

**The good news:** after the patch, `adb reboot bootloader` exposes fastboot,
and fastboot can flash a stock `boot` image, so a bad Magisk boot is reversible
*as long as Android still boots and ADB works*.

**The bad news:** the patch is in the preloader. If the phone stops booting
Android, the normal route to fastboot is gone. The stock fastboot button combo
is reported to stop working after the patch (see the upstream patcher's
README). The recovery path is the preloader DA mode:

- Power off, hold **Volume Up + Volume Down + Power**, plug USB, and
  `22d9:0006` should enumerate.
- On the tested unit this was re-tested **after** the patch: the handshake
  succeeded and a read-only `printgpt` session read the full GPT.
- That proves the DA session is reachable. A via-DA **write** (`w boot`) was
  not exercised in a recovery scenario, but it is the same DA interface used
  for the pre-patch backup.
- **Test it yourself after Step 5 and before Step 7.** If the DA session works,
  you have a recovery route for a non-booting boot image.

No BROM (`0e8d:0003`) or test-point recovery was established. Treat a damaged
preloader as a service-centre repair.

**Do not** use `fastboot oem lock`, `fastboot flashing lock`, or any relock
command while any modified image is installed.

---

## Tools

This repo contains:

- `patches/mtkclient-preloader-handshake.patch` — the `Port.py` change that
  makes mtkclient talk to the OPLUS `22d9:0006` preloader (READY banner,
  pipelined `A0 0A 50 05`, search for `5F F5 AF FA`, and a handshake path when
  the DA has already claimed the USB interface).
- `scripts/` — a Docker-based mtkclient runner, a scoped `cdc_acm` unbinder, a
  preloader watcher, a full-backup script, and a read-only root verifier.
- `known-good/F.07.md` — hashes from the tested unit.

Not redistributed here (get them from their projects, verify the hashes):

| Tool | Where | SHA-256 |
| --- | --- | --- |
| `DA_BR_MT6853.bin` | [mtkclient discussion #61](https://github.com/bkerler/mtkclient/discussions/61); a signed MTK DA v3.3001 | `b7fe61c03c731753f489e5975759bbb8bd5369a554058397105a2b7bf40943ab` |
| Preloader patcher | [Shocked-Cat/oppo-mtk-fastboot-unlock](https://github.com/Shocked-Cat/oppo-mtk-fastboot-unlock) (AGPL-3.0) | verify the commit `019ebaa…` |
| Magisk v31.1 APK | [topjohnwu/Magisk releases](https://github.com/topjohnwu/Magisk/releases/tag/v31.1) | `89cefac0a318afa39fb3880c45c87b036c05bc1ebf02a7a715b7f8d7c26ac6e7` |

Put the DA at `da/DA_BR_MT6853.bin` (the directory is git-ignored). Verify:

```sh
sha256sum da/DA_BR_MT6853.bin
```

Build the mtkclient container once:

```sh
./scripts/build-container.sh
```

The container installs mtkclient at the pinned commit, applies this repo's
patch, and runs it. It is `--privileged` because it needs raw USB and a
vendor-scoped `/sys` write; review `scripts/` before running. The only driver
it unbinds is `cdc_acm` on vendor IDs `22d9` and `0e8d`. **Never** unbind
`usbhid` or a class-wide driver.

> If you prefer a host install: clone mtkclient at commit `f591dcf…`, apply
> `patches/mtkclient-preloader-handshake.patch`, install its requirements, and
> run `mtk.py` as root with a udev rule for `22d9:0006`. The container is only
> a convenience for hosts that cannot claim USB devices.

---

## Step 1 — identify the phone

```sh
adb devices -l
adb shell getprop ro.product.model
adb shell getprop ro.build.display.id
adb shell getprop ro.boot.hardware
adb shell getprop ro.vendor.oplus.regionmark
adb shell getprop ro.boot.flash.locked
```

Expected: `RMX2111`, `RMX2111_11_F.07`, `mt6853`, `OCA`, `1`.

---

## Step 2 — get a preloader/DA session

1. Power the phone **off** (not reboot). Unplug USB.
2. Start the watcher in a terminal:

   ```sh
   mkdir -p work
   ./scripts/watch-preloader.sh 300 printgpt --loader /da/DA_BR_MT6853.bin | tee work/printgpt.txt
   ```

3. Hold **Volume Up + Volume Down + Power** together.
4. While holding all three, plug the USB cable into the PC.
5. Keep holding until the watcher prints `preloader detected` (the phone screen
   stays black; that is normal). Release the buttons.

The preloader window is only about 8 seconds. If it is missed, unplug, power
off, and repeat.

A successful session prints the DA handshake and the GPT. The important lines:

```
Preloader - HW code:            0x996
Preloader - Target config:      0x5
Preloader -   SBC enabled:      True
Preloader -   SLA enabled:      False
Preloader -   DAA enabled:      True
...
Main - Handling da commands ...
```

`DA hash mismatch (0xc0070004)` may appear. On the tested F.07 unit it was
logged but **non-fatal**: `printgpt`, reads, and the eventual `boot1` write all
completed and the readback matched. Do not treat it as a green light for
blind writes; if a read or write fails, stop and re-establish the session.

If the phone is not seen:

- Confirm `lsusb -d 22d9:0006` during the button hold.
- Use a USB 2.0 port and a data cable.
- Hold the buttons **before** plugging in.
- The container needs `/dev/bus/usb` and `/sys`; check `docker info`.

Each `mtk.sh` invocation is a fresh preloader session. After a command exits,
power-cycle and repeat the combo for the next command.

---

## Step 3 — back up

Back up at least `boot1`, `boot2`, the Android `boot`, and `vbmeta`. A full
backup of every non-userdata partition is strongly recommended: it is the only
copy of calibration, modem, and identity data.

### 3a. Read the two boot regions

`boot1` and `boot2` are 4 MiB UFS boot regions, separate from the GPT
partitions. Read each in its own session:

```sh
./scripts/watch-preloader.sh 120 rf boot1.bin --parttype boot1 --loader /da/DA_BR_MT6853.bin
./scripts/watch-preloader.sh 120 rf boot2.bin --parttype boot2 --loader /da/DA_BR_MT6853.bin
```

On the tested unit both were identical, 4,194,304 bytes. Verify:

```sh
ls -l work/boot1.bin work/boot2.bin
sha256sum work/boot1.bin work/boot2.bin
```

### 3b. Full non-userdata backup

```sh
./scripts/backup-all.sh
```

This reads the 59 partitions listed in `scripts/partitions.txt` (everything
except `userdata`, including `super` and `cache`), about 10.5 GB, into
`work/stock-backup/`. It uses one batch `r` command, which is important:

> **Do not use `rl` into a new directory during a live DA session.** The
> connection code looks for `.state` in the output directory, misses the live
> `/work/.state`, and tries a preloader handshake against the already-connected
> DA. That desynchronises the session. Use the batch `r` form instead.

Compare every file's size with the `printgpt` output, then hash:

```sh
cd work/stock-backup
sha256sum ./*.bin > SHA256SUMS
```

Keep these files offline. They contain device-unique data (IMEI, calibration,
modem). **Never upload them.** The `boot.bin` here is also the stock image you
will patch with Magisk.

---

## Step 4 — patch boot1

Use the upstream patcher on a **copy** of your stock `boot1.bin`:

```sh
git clone https://github.com/Shocked-Cat/oppo-mtk-fastboot-unlock
cd oppo-mtk-fastboot-unlock
git checkout 019ebaa72d3e11164a0767ec8165ab96cf063f16
python3 path_preloader.py ../work/boot1.bin
```

The patched image is written to `preloader_path/boot1.bin` inside the patcher
clone. Copy it into the guide's `work/` directory (the mtkclient container sees
`work/` as `/work`):

```sh
cp preloader_path/boot1.bin ../work/boot1-patched.bin
ls -l ../work/boot1-patched.bin      # must be 4,194,304 bytes
sha256sum ../work/boot1-patched.bin
cd ..
```

On the tested F.07 unit:

| Image | SHA-256 |
| --- | --- |
| Stock `boot1` | `be4c2a659bbba74a04a45c02f089dbcb0390c3b63b53faa67467621fbe50eff0` |
| Patched `boot1` | `2d2408864cac3fef72a3079e469c1ce3434dd7fc72b9d61a1950c52f8ba26983` |

If your stock `boot1` matches `be4c2a…`, the patched output **must** match
`2d2408…`. If it does not, stop: your firmware/patcher version differs. Do not
flash an image you cannot account for.

---

## Step 5 — flash boot1 and verify

This is the write that matters.

```sh
./scripts/watch-preloader.sh 180 wf boot1-patched.bin --parttype boot1 --loader /da/DA_BR_MT6853.bin
```

Expected: `Wrote ... to sector 0 with sector count 8192.`

Read it back and compare:

```sh
./scripts/watch-preloader.sh 120 rf boot1-readback.bin --parttype boot1 --loader /da/DA_BR_MT6853.bin
sha256sum work/boot1-readback.bin
cmp work/boot1-patched.bin work/boot1-readback.bin && echo "readback matches"
```

The readback must be byte-for-byte identical. If it is not, **do not reboot**;
re-read and investigate.

`mtk reset` may stall after a successful write (observed). Unplug USB, hold
Power until the phone restarts, and let Android boot normally. A black screen
during the DA session is not a brick.

After Android boots, confirm the bootloader is still locked but OEM unlocking
is allowed:

```sh
adb shell getprop ro.boot.flash.locked          # 1
adb shell getprop ro.boot.verifiedbootstate     # green
adb shell getprop sys.oem_unlock_allowed     # 1
```

**Pre-flight recovery test:** this was verified read-only after the patch on
the reference unit. Still do it before Step 7: power off, use the preloader
combo, and run `printgpt`. If the DA session works, you have a recovery route
for a non-booting boot image. If it does not, stop and reassess.

---

## Step 6 — unlock the bootloader

```sh
adb reboot bootloader
fastboot devices
fastboot getvar is-userspace     # no
fastboot getvar unlocked         # no
fastboot flashing unlock
```

The phone shows an unlock confirmation. Follow the on-screen volume-key
instructions to select **Yes/Unlock**. **This erases user data.**

Then:

```sh
fastboot getvar unlocked         # yes
fastboot reboot
```

Complete Android setup. Re-enable Developer options and USB debugging, and
accept this host's ADB authorization.

> If `fastboot flashing unlock` is not recognized or fastboot never appears,
> stop. The preloader patch did not take effect; do not guess.

---

## Step 7 — Magisk-patch and flash boot

Install the official Magisk v31.1 APK and push the stock boot image:

```sh
adb install -r Magisk-v31.1.apk
adb push work/stock-backup/boot.bin /sdcard/Download/boot.bin
```

On the phone, open Magisk:

1. **Install** → **Select and Patch a File**.
2. Choose `Download/boot.bin`.
3. Wait for `magisk_patched-31100_*.img`.
4. Pull it:

```sh
adb pull /sdcard/Download/magisk_patched-31100_XXXXX.img
```

Verify it is 33,554,432 bytes, then flash:

```sh
adb reboot bootloader
fastboot flash boot magisk_patched-31100_XXXXX.img
fastboot reboot
```

**First boot can take about five minutes at the REALME logo.** On the tested
unit it did, then Android booted. Do not panic-restart during that window.

If it still does not boot after ~6–8 minutes:

```sh
adb reboot bootloader
fastboot flash boot work/stock-backup/boot.bin
fastboot reboot
```

This restores stock boot and should bring Android back. If fastboot is not
reachable because Android is not booting, see [Recovery](#recovery).

> The known-good `942275…` hash in [`known-good/F.07.md`](known-good/F.07.md)
> is from a manual `boot_patch.sh` run, not the app flow. The app method is the
> official, simpler route; its output hash may differ. Verify the **running
> boot partition** hash after flashing (Step 8) rather than expecting the
> app's file to match the manual image.

---

## Step 8 — finish Magisk and verify root

Open the Magisk app. On first launch it may say **“Requires additional
setup”**. Tap **OK**; it reboots. This is normal.

After the reboot:

1. Open Magisk → **Superuser**.
2. Tap **+**, filter for **Shell**, select `com.android.shell` (shared UID),
   and check it.
3. Test:

```sh
adb shell su -c id
# uid=0(root) gid=0(root) groups=0(root) context=u:r:magisk:s0
adb shell su -c '/debug_ramdisk/magisk -v'
# 31.1:MAGISK:R
```

Run the read-only verifier:

```sh
./scripts/verify-root.sh
```

It records the build props, the bootloader state, Magisk presence, the `su`
result, and a 32 MiB hash of the running `boot` partition. Compare that hash
with:

```sh
sha256sum magisk_patched-31100_XXXXX.img
```

Finally, reboot once and re-run `su -c id` **without opening the Magisk app**.
On the tested unit root survived the reboot, so the grant is persistent.

---

## Recovery

### Android still boots, ADB works

```sh
adb reboot bootloader
fastboot flash boot work/stock-backup/boot.bin
fastboot reboot
```

### Android does not boot, but the preloader DA combo still works

The preloader handshake and a read-only `printgpt` session were re-tested
**after** the patch on the reference unit; both succeeded. The write below uses
the same DA interface, but a via-DA write was not exercised in a recovery
scenario:

```sh
./scripts/watch-preloader.sh 180 printgpt --loader /da/DA_BR_MT6853.bin   # read-only check
./scripts/watch-preloader.sh 180 w boot stock-backup/boot.bin --loader /da/DA_BR_MT6853.bin
```

Then power-cycle. If you also need to restore the original preloader:

```sh
./scripts/watch-preloader.sh 180 wf boot1.bin --parttype boot1 --loader /da/DA_BR_MT6853.bin
```

Restoring stock `boot1` removes the fastboot patch. Verify the readback before
resetting.

### Last resort

BROM (`0e8d:0003`) and test-point recovery were **not** established. A paid
tool or service centre may be required. Do not invent a BROM procedure.

### Never

- `fastboot flashing lock` / `fastboot oem lock` with modified images.
- Flash another model's preloader, boot, vbmeta, or calibration.
- OTA update on a patched preloader.
- Upload your backups.

---

## Troubleshooting

| Symptom | What to check |
| --- | --- |
| `22d9:0006` never appears | Buttons held *before* plug-in; USB 2.0 port/data cable; phone fully off; try again. |
| Preloader appears then disappears | The window is ~8 s. Start the watcher first. |
| `Device detected` but handshake fails | Apply `patches/mtkclient-preloader-handshake.patch`; confirm `Port.py` hash `4c0c86…`; confirm mtkclient commit. |
| Container-first session fails handshake | Start `watch-preloader.sh` first; it waits for `22d9:0006` and starts the container after detection. A container started before the phone entered preloader mode failed the handshake in testing. |
| `DA hash mismatch (0xc0070004)` | Non-fatal on this unit; continue only if reads/writes succeed and readback matches. |
| `rl` hangs or desyncs | Use the batch `r` form; do not `rl` into a new directory during a live session. |
| `mtk reset` hangs | Unplug and power-cycle; this was observed after a successful write. |
| `adb` says `unauthorized` | Unlock the phone and accept the USB-debugging prompt; re-enable USB debugging after the unlock wipe. |
| Stuck at REALME logo | Wait ~5 min on first Magisk boot. Then restore stock `boot` via fastboot. |
| `su: Permission denied` | Install/open Magisk, accept additional setup, grant Shell in Superuser → `+`. |
| `su` not found | Magisk's `/product/bin` overlay is missing; finish the app setup; check `/product/bin/su`. |
| No fastboot after patch | `adb reboot bootloader` from booted Android; the button combo is reported disabled by the patch. |

---

## Limitations

- **One unit, one firmware.** F.07/OCA only. The preloader patch is
  model- and build-specific.
- **Post-patch recovery:** the preloader DA session was re-tested read-only
  (`printgpt`); a via-DA write was not exercised in a recovery scenario.
- **No BROM/test-point recovery.**
- **Magisk v31.1 only.** Newer Magisk versions may change the app setup or
  `su` grant flow.
- **No OTA safety.** An OTA can overwrite the patched preloader.
- **Not tested on 6 GB or other regions.** Do not assume they are identical.
- The `DA_BR_MT6853.bin` is a signed MediaTek binary and is not included here.

---

## Appendix A — manual boot patch

The tested known-good Magisk image was produced by running the official APK's
`boot_patch.sh` on the phone with:

```text
KEEPVERITY=true
KEEPFORCEENCRYPT=true
PATCHVBMETAFLAG=false
RECOVERYMODE=false
LEGACYSAR=false
BOOTMODE=true
pre-init partition: cache
```

This is a reference for identifying the tested image, not the recommended
path. Use the Magisk app flow in Step 7 unless you specifically need to
reproduce that image. The app's patched image may have a different SHA-256.

## Credits and licenses

This guide builds on:

- [Shocked-Cat/oppo-mtk-fastboot-unlock](https://github.com/Shocked-Cat/oppo-mtk-fastboot-unlock)
  (AGPL-3.0) — the `boot1` patch and the exact-model report
  ([issue #27](https://github.com/Shocked-Cat/oppo-mtk-fastboot-unlock/issues/27)).
- [bkerler/mtkclient](https://github.com/bkerler/mtkclient) (GPL-3.0) and
  [discussion #61](https://github.com/bkerler/mtkclient/discussions/61) for the
  MT6853 DA.
- [topjohnwu/Magisk](https://github.com/topjohnwu/Magisk) (GPL-3.0).
- The XDA thread
  [“RMX2111 Realme 7 5G — Switch Preloader mode to Brom mode”](https://xdaforums.com/t/rmx2111-realme-7-5g-switch-preloader-mode-to-brom-mode.4719461/).

License:

- Guide text: **CC BY-SA 4.0** — see [`LICENSE`](LICENSE).
- Original scripts: **MIT** — see [`LICENSE-MIT`](LICENSE-MIT).
- `patches/mtkclient-preloader-handshake.patch`: **GPL-3.0**, as a derivative
  of mtkclient — see [`patches/README.md`](patches/README.md).
- No third-party binaries are vendored; third-party tools keep their own
  licenses.

Not affiliated with Realme, OPPO, MediaTek, or the Magisk project. Trademarks
belong to their owners. Use at your own risk.
