# Building and validating GS750E-L3

Use the [complete source archive](https://github.com/Yamar50/GS750E-L3/releases/download/v1.0.0/GS750E-L3-1.0.0-source.tar.zst) from Releases. The Git tree omits the large archives under `upstream/`. The release contains both the editable project and all nine pinned input archives. Check its outer SHA-256 first.

Use Ubuntu 24.04 or a comparable case-sensitive Linux system with a fresh unprivileged build account. Allow at least 32 GiB of free space. Use absolute paths without spaces. No vendor image, switch backup or pre-existing key is needed. Install build prerequisites as administrator.

```sh
sudo apt-get update
sudo apt-get install build-essential clang flex bison g++ gawk gettext git libncurses-dev \
  libssl-dev python3-setuptools rsync swig unzip zlib1g-dev file wget zstd libelf-dev \
  python3-pyelftools patch perl bzip2 xz-utils squashfs-tools device-tree-compiler curl \
  ca-certificates jq time
```

Build as the unprivileged user. Start in the download directory. The commands extract the 1.0.0 sources into a new directory, skipping the original top-level folder. The build script creates the `work` directory.

```sh
mkdir GS750E-L3-1.0.0
tar --zstd -xf GS750E-L3-1.0.0-source.tar.zst -C GS750E-L3-1.0.0 --strip-components=1
cd GS750E-L3-1.0.0
sha256sum --quiet -c SHA256SUMS
JOBS=3 bash build.sh "$PWD/work"
python3 tools/verify.py work/dist/*-sysupgrade.bin work/dist/*.tar.gz
```

The output pair is in `work/dist/`. The current build script and release downloads use `GS750E-L3-1.0.0-sysupgrade.bin` and `GS750E-L3-1.0.0-luci.tar.gz`. Keep each image with its own bundle, since the image pins the bundle digest. Never publish your working directory or signing keys. To verify the downloaded release instead, point `tools/verify.py` at its two downloaded artifacts.

The firmware and RAM bundle are unchanged from RC1. The device marker remains `1.0.0-rc1`. The original launcher is in `overlay/sbin/gs750e-luci-external`. The separate HTTP launcher in `tools/gs750e-luci-external` is installed after flashing as described in [LuCI setup](LUCI.md).

## Provenance and limits

- The target is OpenWrt `r38580-87b6393560` on `realtek/rtl839x`. The archive contains the OpenWrt source, packages feed, LuCI, ustp and dependency cache. The build checks `upstream.sha256` and `reference/downloads.sha256` before use. The top-level OpenWrt configuration selects the GS750E, bonding and the on-link package. The kernel configuration is a reference, with local initramfs paths removed.
- Both driver patches apply to the pinned tree. The `rstp/` transforms add status, port policy and fast aging to ustp. The application under `package/` handles neighbor routes. `overlay/` and `tools/stage.py` assemble a clean default system. LuCI lives in a separate RAM bundle.
- The image contains the GS750E kernel, DTB, base packages and MIPS programs. The optional GUI bundle excludes debug data. Toolchain versions, generated keys and build timestamps can affect binary hashes. Use the verifier above on the matching firmware and UI bundle.
- Device limit is 7,733,248 bytes for sysupgrade. The separate stock installer limit is smaller. No factory image is provided here.
