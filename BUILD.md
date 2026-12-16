# Build and validation

Use the [complete source archive](https://github.com/Yamar50/openwrt-gs750e/releases/download/v1.0.0-rc1/openwrt-gs750e-1.0.0-rc1-source.tar.zst) from Releases. The Git tree omits the large archives under `upstream/`. The release contains both the editable project and all nine pinned input archives. Check its outer SHA-256 first.

Use Ubuntu 24.04 or a comparable case-sensitive Linux system with a fresh unprivileged build account. Allow at least 32 GiB of free space. Use absolute paths without spaces. No vendor image, switch backup or pre-existing key is needed. Install build prerequisites as administrator.

```sh
sudo apt-get update
sudo apt-get install build-essential clang flex bison g++ gawk gettext git libncurses-dev \
  libssl-dev python3-setuptools rsync swig unzip zlib1g-dev file wget zstd libelf-dev \
  python3-pyelftools patch perl bzip2 xz-utils squashfs-tools device-tree-compiler curl \
  ca-certificates jq time
```

Build as the unprivileged user. The final argument must name a new directory.

```sh
tar --zstd -xf openwrt-gs750e-1.0.0-rc1-source.tar.zst
cd openwrt-gs750e-1.0.0-rc1
sha256sum --quiet -c SHA256SUMS
JOBS=3 bash build.sh "$PWD/work"
python3 tools/verify.py work/dist/*.bin work/dist/gs750e-luci.tar.gz
```

The output pair is in `work/dist/`. Keep each image with its own bundle, since the image pins the bundle digest. Never publish your working directory or signing keys. To verify the downloaded release instead, point `tools/verify.py` at its two downloaded artifacts.

## Provenance and limits

- The target is OpenWrt `r38580-87b6393560` on `realtek/rtl839x`. The archive contains the OpenWrt source, packages feed, LuCI, ustp and dependency cache. The build checks `upstream.sha256` and `reference/downloads.sha256` before use. The top-level OpenWrt configuration selects the GS750E, bonding and the on-link package. The kernel configuration is a reference, with local initramfs paths removed.
- Both driver patches apply to the pinned tree. The `rstp/` transforms add status, port policy and fast aging to ustp. The application under `package/` handles neighbor routes. `overlay/` and `tools/stage.py` assemble a clean default system. LuCI lives in a separate RAM bundle. No periodic port logging package is selected.
- This RC reuses the previously compiled GS750E kernel, DTB, base packages and MIPS programs. The filesystem was reassembled offline with the public profile. The optional GUI uses the matching package outputs with debug information removed. Its 15 ELF files were checked for identical allocated sections after stripping. The public tree builds the same feature set from source. The full clean Linux compilation has not been repeated for this RC. Do not expect bit-for-bit identical files across toolchains.
- Offline checks include a second identical assembly, board and flash limits, kernel and header CRCs, fwtool metadata, six damaged images, the console node, the UI manifest and the absence of the periodic exporter. A successful offline check does not imply a successful flash, boot or forwarding test.
- Device limit is 7,733,248 bytes for sysupgrade. The separate stock installer limit is smaller. No factory image is provided here.
