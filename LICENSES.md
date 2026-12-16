# Source and license guide

This is an unofficial collection of OpenWrt components and switch-specific modifications. Each component retains its own license and notices. The [release source archive](https://github.com/Yamar50/openwrt-gs750e/releases/download/v1.0.0-rc1/openwrt-gs750e-1.0.0-rc1-source.tar.zst) includes the upstream trees and dependency sources. See [build instructions](BUILD.md) and [third-party notices](THIRD-PARTY-NOTICES.txt).

| Component | Source and terms |
|---|---|
| Linux / DSA / Ethernet driver changes | OpenWrt realtek files and the two patches in `patches/`. [GPL-2.0](GPL-2.0.txt). |
| On-link manager | `package/gs750e-onlinkd/`, GPL-2.0-only. |
| RSTP | Source in `upstream/ustp-*.tar.zst`, changes in `rstp/`, and OpenWrt init integration in `overlay/`. See the original copyright notices and GPL-2.0. |
| LuCI | [LuCI notice](LuCI-NOTICE.txt) and [Apache-2.0](Apache-2.0.txt). Changes include moving the memory, storage and port modules, adjusting status refresh and cache tokens, and adding network and status views. Original project additions retain their source notices. |
| Original packaging, documentation and MIT-marked files | [MIT](MIT.txt). This grant does not replace licenses on upstream code. |
| Other runtime components and tools | Consult the package Makefiles, source archives, [LGPL-2.1](LGPL-2.1.txt), [certificate notices](ca-copyright.txt) and individual notices. |

NETGEAR and GS750E identify compatible hardware. No NETGEAR firmware is bundled.
