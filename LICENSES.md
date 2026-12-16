# GS750E 1.0.0-rc1 · ライセンスと対応ソース / Licenses and sources

Yamar50がOpenAI Codexの支援を受けて開発した非公式版です。独自の文書、パッケージ作成用の独自部分、MITと明記したコードには[MIT](MIT.txt)を適用します。GPLなどの指定がある部分と第三者の著作物には、それぞれのライセンスが適用されます。ファームウェア全体を単一のライセンスで配布するものではありません。

This unofficial collection includes separately licensed components. Retain the original copyright, attribution and permission notices. Read each file's headers and applicable upstream terms. The MIT grant covers the original documentation, original packaging and MIT-marked contributions only.

[対応ソース / Corresponding source](https://github.com/Yamar50/openwrt-gs750e/releases/download/v1.0.0-rc1/openwrt-gs750e-1.0.0-rc1-source.tar.zst) · [ビルド方法 / Build](BUILD.md) · [権利表示 / Notices](THIRD-PARTY-NOTICES.txt) · [補足 / Supplement](SUPPLEMENT.txt)

| 対象 / Component | 条件と変更箇所 / Terms and changes |
|---|---|
| OpenWrt | `COPYING` at revision `87b6393560` sets [GPL-2.0-only](GPL-2.0.txt) subject to individual exceptions. See the original files for package terms. |
| Linux and Realtek Ethernet / DSA | [GPL-2.0-only](GPL-2.0.txt). The patches in `patches/` change LACP frame transmission in `rtl838x_eth.c` and multicast database handling for LAG members in `otto_dsa.c`. |
| GS750E on-link manager | [GPL-2.0-only](GPL-2.0.txt), `package/gs750e-onlinkd/`. Installs IPv4 and IPv6 host routes on selected interfaces. |
| RSTP | OpenWrt ustp `1be05eb1`, GPL-2.0 package. `rstp/` adds status, port policy and fast aging. `overlay/` contains service startup and bridge integration. The RSA Data Security MD5 attribution is in section 07 of the notices. |
| LuCI | [Apache-2.0](Apache-2.0.txt) with [LuCI NOTICE](LuCI-NOTICE.txt) and component-specific exceptions. See [reuse notes](REUSE.md) and [graphics](graphics.tsv). |
| Runtime, tools, certificates | See [LGPL-2.1](LGPL-2.1.txt), [CA notices](ca-copyright.txt), the musl, GCC runtime, ISC and additional notices, and the corresponding package sources. |
| Documentation and original packaging | [MIT](MIT.txt) for the original contributions. Incorporated code and derived upstream portions retain their own terms. |

## 配布物とソースの対応 / Source inventory

- [packages.tsv](packages.tsv) はファームウェアの76パッケージ、追加のustpd、RAM版LuCIの24コンポーネントを掲載します。The firmware rows use the installed APK version and declared license. RAM bundle versions identify their source snapshot. Recipe labels do not override individual notices.
- [rootfs.tsv](rootfs.tsv) and [symlinks.tsv](symlinks.tsv) cover regular files and symlinks in the image filesystem and RAM UI. `matches` and `differs` refer to the packaged digest or the UI manifest. `untracked` means there is no packaged file digest, for example generated APK database files and additions in `overlay/`. See [changes.tsv](changes.tsv) for transformations.
- [local-files.tsv](local-files.tsv) maps source files in the editable project to notices and terms. The file list excludes itself. The English and Japanese manuals reference the same release.
- In the full source archive, `upstream/` includes OpenWrt, packages, LuCI, ustp and the download cache. Recipe prefixes `openwrt/`, `packages/` and `luci/` refer to the unpacked trees. `package/` refers to this project. Look up dependency names in `upstream/dl.tar.zst` or the separate files under `upstream/`. Build inputs are pinned in `upstream.sha256` and `reference/downloads.sha256`.

NETGEAR and GS750E identify compatible hardware. Obtain NETGEAR firmware separately from its publisher. This project does not distribute it.
