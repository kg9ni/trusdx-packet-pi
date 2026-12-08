# Image / SD card size (measured 2026-12-08)

Measurements from the OptiPlex build tree
`~/projects/kg9ni-5-shareable-station/dist/` (read of ext4 superblock;
no write to the image).

## What we measured

| Item | Size |
|------|------|
| Stock Lite base raw | 2.57 GiB |
| Stock Lite base `.xz` | **~438 MiB** download |
| Customized raw (current build) | **6.57 GiB** (script adds **+4 GiB**, then never shrunk) |
| Root partition size after grow | 6.1 GiB |
| **Root filesystem used** | **~2.13 GiB** (stock was ~1.62 GiB) |
| Root free inside that large partition | ~3.93 GiB empty |
| Boot FAT used (approx.) | ~83 MiB of 512 MiB |
| Customized `.img.xz` in `dist/` | **59 MiB and corrupt** (`xz` test fails) — **do not download/use** |

So almost all of the 6.6 GiB file is **empty space** left after `qemu-img resize +4G` for chroot builds.

## Does first boot expand?

Raspberry Pi OS still ships **`resize2fs_once`** / grow helpers in this image
(strings present). We strip only the interactive `firstboot` wizard from
`cmdline.txt`. The build script now also `systemctl enable resize2fs_once`
and **shrinks** the image after customize so the download is small; on a
larger card, first boot should grow root to fill the SD.

## Card size answer

| Card | Feasible? |
|------|-----------|
| **2 GB** | **No.** Used content alone is ~2.2 GiB (root used + boot), larger than the card. |
| **4 GB** | **Tight but plausible** after shrink (~3 GiB class image + first-boot expand). Leave a little free; not recommended as the “happy path”. |
| **8 GB** | **Practical minimum to recommend.** Comfortable headroom. |
| **16 GB+** | Fine; expands on first boot. |

## Download size (what to expect)

- Current broken artifact: ignore the 59 MiB file.  
- After a good rebuild with shrink + `apt clean`: expect on the order of
  **~0.5–0.8 GB** compressed (stock Lite is already ~0.44 GB; we add
  ~0.5 GiB of packages/modems). Exact number needs a successful re-compress.  
- Older personal bake on this machine was **~718 MiB** `.xz` for a similar
  grown (unshrunk) 6.7 GiB raw image — that is a ceiling if shrink is skipped.

## Size-sensitive build steps

- Chroot installs **build-essential / cmake** and compiles mercury /
  openNMSmodem — needs temporary free space (**why +4 GiB** exists).  
- Leaving build deps and `/var/cache/apt` behind inflates the image —
  chroot now removes build packages and cleans apt after builds.  
- Final **shrink** (`resize2fs -M` + truncate) is what makes the download
  and small cards workable.

**A full rebuild was not run in this pass** — script/docs only. Re-run
`build-image.sh` when Ernie wants a new `.img.xz`.
