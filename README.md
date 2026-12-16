# GS750E-L3 — OpenWrt-based Layer 3 Switch Firmware

**English** · [日本語](README.ja.md) · [Editable sources](GS750E-L3-project.tar.gz) · [v1.0.0-rc1](https://github.com/Yamar50/GS750E-L3/releases/tag/v1.0.0-rc1) · [Install and return to stock](INSTALL.md) · [日本語の導入・復旧手順](INSTALL.ja.md)

GS750E-L3 is unofficial firmware for the NETGEAR GS750E. It adds hardware-assisted IPv4 and IPv6 routing between trusted VLANs. It targets the RTL8393M and uses OpenWrt `r38580-87b6393560` with Linux `6.18.64`.

## Where to host LuCI and how to set its URL

**The switch can fetch the [RC1 LuCI bundle directly from GitHub](https://raw.githubusercontent.com/Yamar50/GS750E-L3/main/bundles/GS750E-L3-1.0.0-rc1-luci.tar.gz).** To host it yourself, serve the same file without unpacking it. To conserve flash space, the switch downloads LuCI at startup and runs it in RAM. **If the download fails, the switch boots without LuCI.** Switching and SSH remain available.

The official OpenWrt 24.10.0 image used during installation includes LuCI and needs no external web server.

**Open [http://192.168.1.1/](http://192.168.1.1/) in your browser.** Substitute the switch's management IP if it has changed. After the [one-time HTTP launcher setup](LUCI.md), you can sign in without specifying a port, preparing a certificate or keeping an SSH connection open.

HTTP leaves passwords and sessions unencrypted. Limit access to a trusted management LAN. The download URL for the LuCI bundle can still use HTTPS.

[Server requirements, startup and login](LUCI.md) · [ASIC L3 setup and verification](L3.md)

## Install GS750E-L3 from NETGEAR firmware

**Stock firmware → official OpenWrt → GS750E-L3.** Back up the switch and leave one management cable to port 2. Updates erase settings.

| Step | Interface and download |
|---|---|
| 1 | In the vendor UI, switch to NETGEAR firmware 1.0.1.8 if needed.<br>Obtain the stock firmware from the official NETGEAR website or another trusted source. |
| 2 | In that same UI, install the [official OpenWrt 24.10.0 factory.bix](https://downloads.openwrt.org/releases/24.10.0/targets/realtek/rtl839x/openwrt-24.10.0-realtek-rtl839x-netgear_gs750e-squashfs-factory.bix).<br>[OpenWrt download page and SHA-256 checksums](https://downloads.openwrt.org/releases/24.10.0/targets/realtek/rtl839x/) |
| 3 | In official OpenWrt LuCI, install [GS750E-L3-1.0.0-rc1-sysupgrade.bin](https://github.com/Yamar50/GS750E-L3/releases/download/v1.0.0-rc1/GS750E-L3-1.0.0-rc1-sysupgrade.bin). Clear **Keep settings**. |
| 4 | Connect over SSH, run `passwd` and check version, L2 traffic, management and recovery after reboot. |
| 5 | To return to stock, use the NETGEAR image from step 1 and the return procedure below. |

Read the [full instructions, checksums, verification and return procedure](INSTALL.md) first. Never send a sysupgrade file to the vendor UI or interrupt an update.

## Features

| Feature | Operation |
| --- | --- |
| ASIC routing | The on-link manager adds host routes for resolved IPv4 and IPv6 neighbors on selected VLAN devices. Disabled by default. |
| Link aggregation | The LACP transmit fix selects the intended physical port. A multicast database fix handles duplicate operations on non-primary LAG members. |
| RSTP | A patched `ustpd` provides bridge and port status, LAG policy and scoped forwarding database updates. Set up the bridge before adding redundant links. |
| LuCI | Optional matching RAM bundle with ASIC route counters, RSTP, ports and system resources. Custom panels use Japanese labels. |
| SFP (ports 49 and 50) | We verified bidirectional traffic at 1 Gbps full duplex with an RJ45 SFP-GE-T module in each slot, one at a time. [Test procedure and results](INSTALL.md#sfp) |

ASIC forwarding can bypass CPU firewall rules. Only enable [routing](L3.md) between mutually trusted networks. There is no NAT or firewall acceleration.

## Credits and licenses

Yamar50 developed this unofficial project with assistance from OpenAI Codex. Provided without warranty. The original documentation and MIT-marked code use the [MIT license](MIT.txt). The Linux driver changes and on-link manager use [GPL-2.0](GPL-2.0.txt). Third-party code, including LuCI, retains its individual licenses and notices.

[License map](LICENSES.md) · [Third-party notices](THIRD-PARTY-NOTICES.txt) · [Additional notices](SUPPLEMENT.txt) · [Corresponding source](https://github.com/Yamar50/GS750E-L3/releases/download/v1.0.0-rc1/GS750E-L3-1.0.0-rc1-source.tar.zst) · [Build](BUILD.md) · [Checksums](https://github.com/Yamar50/GS750E-L3/releases/download/v1.0.0-rc1/SHA256SUMS)
