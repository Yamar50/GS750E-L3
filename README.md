**[編集用ソース一式 / Editable source](openwrt-gs750e-project.tar.gz)** · [GitHub Releases](https://github.com/Yamar50/openwrt-gs750e/releases)

# OpenWrt for the NETGEAR GS750E

**English** · [日本語](README.ja.md) · [Download v1.0.0-rc1](https://github.com/Yamar50/openwrt-gs750e/releases/tag/v1.0.0-rc1) · [Build from source](BUILD.md)

This unofficial build adds hardware-assisted IPv4 and IPv6 routing between trusted VLANs on the GS750E. It targets the RTL8393M and uses OpenWrt `r38580-87b6393560` with Linux `6.18.64`.

**Release candidate.** The component builds have run on GS750E hardware. This exact public image has been checked offline only. Use a spare switch, an isolated management link and a recovery plan. No warranty is provided. This project is independent of NETGEAR and OpenWrt.

| Feature | Operation |
| --- | --- |
| ASIC routing | The on-link manager adds host routes for resolved IPv4 and IPv6 neighbors on selected VLAN devices. Disabled by default. |
| Link aggregation | The LACP transmit fix selects the intended physical port. A multicast database fix handles duplicate operations on non-primary LAG members. |
| RSTP | A patched `ustpd` provides bridge and port status, LAG policy and scoped forwarding database updates. Set up the bridge before adding redundant links. |
| LuCI | Optional matching RAM bundle with ASIC route counters, RSTP, ports and system resources. Custom panels use Japanese labels. |
| Logging | Normal OpenWrt logging. No periodic port statistics exporter or preset remote log destination. |

Use the 48 copper ports. SFP ports 49 and 50 are outside this release's test scope. Hardware forwarding can bypass CPU firewall rules. Enable it only where all participating networks can communicate freely. This feature does not provide NAT or firewall acceleration.

## Installation

**The `sysupgrade.bin` file is for OpenWrt only.** Never submit it to the NETGEAR web interface. Keep only one management cable connected. Save the current configuration off-device and obtain a known recovery image before proceeding. Both installation stages discard settings. The default management address is `192.168.1.1`. Use a computer with a static address on the same subnet and no competing route.

1. From stock firmware, follow the [upstream GS750E installation notes](https://lists.infradead.org/pipermail/lede-commits/2023-January/017035.html). The development path used NETGEAR 1.0.1.8 and the [official OpenWrt 24.10.0 factory.bix](https://downloads.openwrt.org/releases/24.10.0/targets/realtek/rtl839x/openwrt-24.10.0-realtek-rtl839x-netgear_gs750e-squashfs-factory.bix) as an isolated intermediate step. Check the [official SHA-256 list](https://downloads.openwrt.org/releases/24.10.0/targets/realtek/rtl839x/sha256sums). If the switch already runs compatible OpenWrt, skip this step.
2. Download the [release](https://github.com/Yamar50/openwrt-gs750e/releases/tag/v1.0.0-rc1) image and `SHA256SUMS`. On your computer, check the digest and transfer the file. On macOS use `shasum -a 256 -c` in place of `sha256sum -c`.

```sh
grep '  openwrt-gs750e-1.0.0-rc1-sysupgrade.bin$' SHA256SUMS | sha256sum -c - &&
scp -O openwrt-gs750e-1.0.0-rc1-sysupgrade.bin root@192.168.1.1:/tmp/gs750e.bin
ssh root@192.168.1.1
```

3. On the switch, check the model, compare the printed digest with the release digest, and run the platform test. Stop if any check fails. Do not force the upgrade.

```sh
cat /tmp/sysinfo/board_name
sha256sum /tmp/gs750e.bin
sysupgrade -T /tmp/gs750e.bin
```

4. Only for `netgear,gs750e` after a successful check, run the following command. **This erases settings, including credentials.** Do not interrupt power. Reconnect after boot, verify the new SSH host key and set a unique root password with `passwd` before connecting other cables.

```sh
[ "$(cat /tmp/sysinfo/board_name)" = netgear,gs750e ] && sysupgrade -T /tmp/gs750e.bin && sysupgrade -n /tmp/gs750e.bin
```

Check `cat /etc/gs750e-public` for `1.0.0-rc1`. Restore settings selectively. [Configure LuCI and routing](OPERATE.md). For rollback, use a compatible GS750E OpenWrt sysupgrade image after platform validation. A stock or factory file is unsuitable for that step. If OpenWrt is unreachable, consult the upstream board recovery notes.

## Source and credit

The release's **source.tar.zst** includes the pinned upstream sources and dependencies. GitHub's automatic source zip contains the project tree only. See [BUILD.md](BUILD.md), [licenses](LICENSES.md) and [third-party notices](THIRD-PARTY-NOTICES.txt). Developed with assistance from OpenAI Codex.
