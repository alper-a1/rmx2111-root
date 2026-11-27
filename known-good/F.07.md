# Known-good reference — RMX2111_11_F.07 (OCA)

Observed on one physical unit on 2026-11-27. These values are **reference
points**, not universal constants. Your unit/firmware may differ; verify your
own hashes before flashing anything.

## Device

| Property | Value |
| --- | --- |
| `ro.product.model` | `RMX2111` |
| `ro.product.device` | `RMX2111L1` |
| `ro.build.display.id` | `RMX2111_11_F.07` |
| `ro.build.version.release` | `12` |
| `ro.build.version.security_patch` | `2023-02-05` |
| `ro.boot.hardware` | `mt6853` |
| `ro.vendor.oplus.regionmark` | `OCA` |
| `persist.sys.oplus.region` | `AU` |
| RAM | 8 GB |

## Hashes

| Artifact | Size | SHA-256 |
| --- | ---: | --- |
| Stock `boot1` (UFS boot region) | 4,194,304 | `be4c2a659bbba74a04a45c02f089dbcb0390c3b63b53faa67467621fbe50eff0` |
| Stock `boot2` | 4,194,304 | same as stock `boot1` |
| Patched `boot1` | 4,194,304 | `2d2408864cac3fef72a3079e469c1ce3434dd7fc72b9d61a1950c52f8ba26983` |
| Stock Android `boot` | 33,554,432 | `e0c4c53e7c9a6ad50ba8b4eca365444cbc60ea2af1119b239de571e3162b641c` |
| Stock `vbmeta` | 8,388,608 | `0030e82dd773ef4396b62c64cd7cd3cef237197754ceb7c009633e00c91ff412` |
| Magisk-patched `boot` (manual method) | 33,554,432 | `942275206c90c3caf6d325e83c13106218f26496ebff97973a34b49a5f603083` |
| Magisk v31.1 APK | 10,679,283 | `89cefac0a318afa39fb3880c45c87b036c05bc1ebf02a7a715b7f8d7c26ac6e7` |
| `DA_BR_MT6853.bin` | 817,218 | `b7fe61c03c731753f489e5975759bbb8bd5369a554058397105a2b7bf40943ab` |
| Patched `Port.py` (mtkclient) | — | `4c0c862635e6264aab14f82d979b330798b257b6685b527fb70d549971d73ace` |

mtkclient commit:
`f591dcffa90684ea6e6973c373dd06a8a0a5c640`

Preloader patcher commit:
`019ebaa72d3e11164a0767ec8165ab96cf063f16`

## Observed behavior

- `boot1` and `boot2` were identical on this unit. Only `boot1` was patched.
- The patcher changed the fastboot lock flag from `0x22` to `0x00`, relocated
  the payload, and produced a 4,194,304-byte image.
- The `boot1` write reported `sector 0 with sector count 8192`; the readback
  was byte-for-byte identical.
- `mtk reset` stalled after the write. Unplugging and holding Power booted
  Android normally.
- After the patch, `adb reboot bootloader` exposed real fastboot:
  `is-userspace: no`, `unlocked: no`.
- `fastboot flashing unlock` required on-phone confirmation and wiped data;
  afterwards `unlocked: yes`.
- The Magisk-patched `boot` image took about five minutes to reach Android on
  first boot. Later boots were normal.
- The Magisk app (31.1, versionCode 31100) showed **“Requires additional
  setup”** on first launch; accepting it rebooted the phone.
- Granting Shell (`com.android.shell`, shared UID) in
  Superuser → `+` → filter “Shell” made `su` work.
- Root survived a reboot with the Magisk app closed.
- `su -c id`:
  `uid=0(root) gid=0(root) groups=0(root) context=u:r:magisk:s0`
- `magisk -v`: `31.1:MAGISK:R`
- Running 32 MiB `boot` partition hash: `94227520…603083` (matches the manually
  patched image).
- Zygisk was left disabled.

## Post-patch recovery test (2026-11-27)

- The patched preloader still enumerated as `22d9:0006`.
- A detection-first `sync.py` handshake succeeded on attempt 2
  (`5ff5affa`), hwcode `0x996`.
- A detection-first `printgpt` loaded the DA, uploaded stages 1/2, added the
  extensions, and read the full GPT. `DA hash mismatch (0xc0070004)` was logged
  but was non-fatal.
- A container started **before** the phone entered preloader mode failed the
  handshake. Detection-first (`watch-preloader.sh`) is required.
- A via-DA write in a recovery scenario was not exercised.

## Partition backup

59 non-userdata partitions, 10,527,670,272 bytes total. The exact list is in
`scripts/partitions.txt`. `userdata` was not backed up.

## Not included in this repository

- `DA_BR_MT6853.bin` (signed MediaTek download agent; third-party)
- Magisk APK (get it from the official release)
- Stock or patched partition images (device-specific; keep them local)
- Any device-unique data (IMEI, calibration, serials)
