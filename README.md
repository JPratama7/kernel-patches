# kernel-patches

Custom Linux kernel patches for the Lilium kernel, maintained locally.

Forked from [sirlucjan/kernel-patches](https://github.com/sirlucjan/kernel-patches)
(archived), which this repo replaces as the patch source for the
[linux-lilium PKGBUILD](https://github.com/JPratama7/arch-builder).

## Layout

Patches live under a per-kernel-version directory matching the upstream layout:

```
7.3/
  arch-patches-sep/            Arch Linux patches
  bore-patches/                BORE scheduler
  bore-v2-patches/             BORE 7.0.1 (testing channel)
  bore-v3-patches/             BORE 7.0.6 (stable) for 7.3.10
  bore-v4-patches/             BORE 7.1.0r2 (testing channel) for 7.3.10
  lru-marie-patches/           LRU-MARIE
  lru-marie-v2-patches/        LRU-MARIE 1.0.0-rc1
  lru-cast-patches/            CAST (self-tuning LRFU, Marie successor)
  lru-cast-v2-patches/         CAST v0.2.10
  lru-cast-v3-patches/         CAST v0.2.11
  lru-cast-v4-patches/         CAST v0.3.0
  poc-selector-patches/        POC scheduler selector
  poc-selector-v2-patches/     POC selector v3.0.1 (testing channel)
  poc-selector-v3-patches/     POC selector v3.0.2
  poc-selector-v4-patches/     POC selector v3.0.2 for 7.3.10
  poc-selector-v5-patches/     POC selector v3.1.0 (testing channel) for 7.3.10
  prjc-v3-patches/             CachyOS PRJC for 7.3.7
  io_uring-patches/            io_uring fixes
  io_uring-v4-patches/         io_uring fixes, EPOLL_CTL fixed-file support
  io_uring-v5-patches/         io_uring fixes, selected 7.4-rc5 backports
  io_uring-v6-patches/         io_uring fixes for 7.3.10
  io_uring-v7-patches/         io_uring fixes for 7.3.11 (MSG_WAITALL MSG_PEEK/MSG_TRUNC, sqpoll 32-bit)
  io_uring-patches-v7-sep/     same, separate files
  xhci-patches/                xhci fixes
  xhci-v3-patches/             xhci fixes, sideband updates
  xhci-v4-patches/             xhci fixes, sideband series v8
  xhci-v5-patches/             xhci fixes, sideband series v8 + num_active_eps + DbC guard
  amdgpu-patches/              amdgpu fixes (merged)
  amdgpu-v2-patches/           amdgpu fixes + sysfs cleanup on init errors
  amd-pstate-patches/
  cachyos-fixes-patches-v2-sep/
  bbr3-cachyos-patches/
  cpu-cachyos-patches/
  cpuidle-patches/
  kbuild-cachyos-patches/
  reflex-patches/
  v4l2loopback-patches/
  adios-iosched-default-on-patches/
  adios-iosched-default-on-v2-patches/
  adios-iosched-default-on-v3-patches/  ADIOS 3.3.0r3
  handheld-patches/
  handheld-v2-patches/         CachyOS handheld update
  handheld-v3-patches/         CachyOS handheld for 7.3.7
  handheld-v4-patches/         CachyOS handheld reissued for 7.3.7 (Dec 2)
  hardened-patches/            CachyOS hardened patchset
  block-patches-all/
  hdmi-patches/
  vesa-patches/
  zram-patches/
  zram-v3-patches/             zram zcomp rework v7
  zstd-patches/
  zstd-v3-patches/             zstd v1.6.0 final
  snd-codecs-patches/
  amd-iommu-patches/
  clang-patches/
```

The PKGBUILD fetches patches from

```
https://raw.githubusercontent.com/JPratama7/kernel-patches/main/${_major}/
```

## Adding a new kernel version

1. Create `7.4/` mirroring the layout above.
2. Update the PKGBUILD `_major` (and version-specific paths in `source=()`).
3. Verify with the apply order used by the PKGBUILD's `prepare()`:
   RT patch first, then all patches in `source=` order. Run
   `patch -Np1 -F2 --input=<patch>` on a fresh `linux-$ver` tree and
   confirm no hunk fails with "FAILED".

## Patch update rule

Never delete a patch file. When an updated version of an existing patch
arrives, keep the old file in its directory and put the new file in a
sibling `<name>-v2-patches/` directory (`bore-patches` →
`bore-v2-patches`, same as `zram-patches` → `zram-v2-patches`). Further
updates go to `-v3`, `-v4`, etc.

## Notes

- `scripts/watch-sources.sh` checks the upstream sources (stable queue,
  RT patchset, CachyOS, Seafoam-Labs, linux-tkg, regzbot) plus a patchwork
  stability scan (fix-class patches for amdgpu/i915/xhci/io_uring) and marks
  what's new since the last run. Run it before bumping `pkgver`; last-seen
  state lives in `.watch/` (gitignored).
- Patch files are byte-identical to the archived upstream originals
  (sha256sums in the PKGBUILD match).
- Local patches no longer used (e.g. xswap experiments) are kept out of
  this repo.