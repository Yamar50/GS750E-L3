# Install OpenWrt on a GS750E and return to stock

[日本語](INSTALL.ja.md) · [Overview](README.md) · [LuCI](LUCI.md) · [ASIC L3](L3.md) · [Licenses](LICENSES.md)

Install official OpenWrt through the stock firmware’s web interface, then upgrade OpenWrt to GS750E-L3. Follow step 5 only if you want to restore the stock firmware.

| Step | Where | File to use | After reboot |
|---|---|---|---|
| 1. Set the GS750E to stock firmware 1.0.1.8 | Stock firmware web interface | `GS750E_V1.0.1.8.bix` inside the vendor ZIP<br>Obtain the stock firmware from the official NETGEAR website or another trusted source. | Is the GS750E running stock firmware 1.0.1.8? |
| 2. Install official OpenWrt 24.10.0 | Stock firmware web interface | [Official OpenWrt 24.10.0 factory.bix](https://downloads.openwrt.org/releases/24.10.0/targets/realtek/rtl839x/openwrt-24.10.0-realtek-rtl839x-netgear_gs750e-squashfs-factory.bix)<br>[OpenWrt download page and SHA-256 checksums](https://downloads.openwrt.org/releases/24.10.0/targets/realtek/rtl839x/) | Does the bundled LuCI overview show OpenWrt 24.10.0? |
| 3. Upgrade from official OpenWrt to GS750E-L3 | LuCI included with OpenWrt in step 2 | [GS750E-L3-1.0.0-sysupgrade.bin](https://github.com/Yamar50/GS750E-L3/releases/download/v1.0.0/GS750E-L3-1.0.0-sysupgrade.bin) | Does `cat /rom/etc/gs750e-public` over SSH show `1.0.0-rc1`? |
| 4. Verify that you can manage the switch and that it operates normally. | SSH<br>Web interface (only if LuCI is running) | None required | Are settings preserved, and do SSH and forwarding between hosts still work? |
| 5. Restore stock firmware 1.0.1.8 (optional) | SSH on GS750E-L3 | `GS750E_V1.0.1.8.bix` from step 1 | Is stock firmware 1.0.1.8 running again, and does Layer 2 forwarding work between hosts? |

**Official OpenWrt in step 2 includes LuCI.** Use it for the upgrade in step 3 without setting up an external web server. GS750E-L3 does not include LuCI, so connect over SSH after upgrading. For web management, [load the separate LuCI bundle into RAM](LUCI.md).

## Before you start

**Settings will be erased.** Record the model, MAC, firmware version, management IP, VLANs and LAGs. Download a backup using **System → Maintenance → Save Configuration**. Store it privately. Obtain all three files before isolating the switch.

Connect the management PC to port 2 directly or over the same isolated LAN. Connect a second endpoint to port 3 for the forwarding check. Keep this wiring throughout. Remove redundant links such as LAG members or backup paths before starting to avoid loops.

Open the current NETGEAR management address. A factory-default unit without DHCP uses [192.168.0.239](http://192.168.0.239/). Complete any required password change. You can add both `192.168.0.2/24` for stock firmware and `192.168.1.2/24` for OpenWrt to the PC's wired interface in advance. No extra gateway is needed. Check that all addresses are unique and that no other network or VPN takes priority for these destinations.

Never cut power, disconnect the cable or submit an update twice during flashing. A lost session does not prove the switch rebooted. Verify the same unit after every reboot.

Extract the stock ZIP, then check the files in one directory on the PC. Use `sha256sum` on Linux. Stop on any mismatch.

```sh
shasum -a 256 GS750E_V1.0.1.8.bix openwrt-24.10.0-realtek-rtl839x-netgear_gs750e-squashfs-factory.bix GS750E-L3-1.0.0-sysupgrade.bin
```

```text
68de7a697ea9f8ce07b1dba7e61d0c703023e4ec0c225b6bffa22fd93bc4ee02  GS750E_V1.0.1.8.bix
c385266b34030527f84c4cdcf6acdbc51cad16fd1e3136cba8552fd076602297  openwrt-24.10.0-realtek-rtl839x-netgear_gs750e-squashfs-factory.bix
386c6b54c8227279dc0b8a47f0d096865e76fcdcb536b41ee98d412076ee12fc  GS750E-L3-1.0.0-sysupgrade.bin
```

[OpenWrt SHA-256](https://downloads.openwrt.org/releases/24.10.0/targets/realtek/rtl839x/sha256sums) · [GS750E-L3 SHA-256](https://github.com/Yamar50/GS750E-L3/releases/download/v1.0.0/SHA256SUMS)

## 1. Start from NETGEAR 1.0.1.8

Skip this step if already on 1.0.1.8. The [upstream device notes](https://lists.infradead.org/pipermail/lede-commits/2023-January/017035.html) specify downgrading from 1.0.1.10 or later before the web installation. In the NETGEAR interface, choose **System → Maintenance → Firmware Upgrade → Browse** and select `GS750E_V1.0.1.8.bix`. Click **Apply**. After the reboot verify **1.0.1.8** and the MAC on the home page. Stop if the switch refuses the file.

## 2. Install official OpenWrt

Use **Firmware Upgrade** again, this time selecting `openwrt-24.10.0-realtek-rtl839x-netgear_gs750e-squashfs-factory.bix`. Never upload the GS750E-L3 sysupgrade image here. After the reboot, confirm that the wired interface has `192.168.1.2/24`. Open [LuCI](http://192.168.1.1/). Verify **NETGEAR GS750E** and **OpenWrt 24.10.0** under **Status → Overview**. Keep the older intermediate firmware isolated.

## 3. Upgrade from official OpenWrt to GS750E-L3

Version 1.0.0 uses the same firmware as RC1. The device marker remains `1.0.0-rc1`. If you already have RC1 installed, you can skip reflashing.

Use **System → Backup / Flash Firmware → Flash new firmware image → Flash image…** in LuCI. Select `GS750E-L3-1.0.0-sysupgrade.bin`. Compare the displayed SHA-256, uncheck **Keep settings and retain the current configuration**, then click **Continue**. Stop on any error or request to force this upgrade.

After the reboot, run `ssh root@192.168.1.1` from the PC. Check the physical unit, MAC and new host key before updating any old SSH trust entry. Run `passwd` on the switch before using the management UI. The optional RAM UI is loaded separately.

## 4. Check operation

Run these commands over SSH.

```sh
ubus call system board
cat /tmp/sysinfo/board_name
cat /rom/etc/gs750e-public
cat /sys/class/net/lan2/carrier
cat /sys/class/net/lan2/speed
uci get gs750e_onlink.main.enabled
ubus call service list '{"name":"ustpd"}'
```

- Expect `netgear,gs750e`, `r38580-87b6393560`, `1.0.0-rc1`, carrier `1`, and speed `1000` with a gigabit peer. The route manager defaults to `0`. Look for `running` set to `true` for the RSTP daemon. Configuring a bridge is a separate step.
- Assign `192.168.1.3/24` to the endpoint on port 3. Allow ICMP on that endpoint and run `ping -c 5 192.168.1.3` from the PC. After [HTTP setup and LuCI startup](LUCI.md), open [http://192.168.1.1/](http://192.168.1.1/), log in and check the port status. Reboot the switch, then verify the version, password and L2 traffic again. A manually loaded UI needs to be transferred again.
- To verify forwarding without adding IPv4 addresses to the endpoints, use IPv6 link-local addresses. On macOS, find each wired address beginning with `fe80::` using `ifconfig`. Run `ping6 -c 5 fe80::1234%en0` from each endpoint. Substitute the other endpoint's address and the local sending interface name. Allow ping on each endpoint.
- For an ASIC test, keep management on port 2. Use separate trusted VLANs on ports 3 and 4 with one endpoint each and a switch gateway in each subnet. Follow the [routing guide](L3.md) and compare hardware counters before and after IPv4 and IPv6 traffic between endpoints. Pinging only the switch cannot demonstrate offload. Restore any VLANs and routes changed for the test.

## 5. Return to NETGEAR 1.0.1.8

**This operation erases OpenWrt and overrides its metadata check. A wrong image or power failure can make the switch unbootable.** Use this procedure only to return from GS750E-L3 to NETGEAR 1.0.1.8. Save the OpenWrt settings you need on the PC.

### 5-1. Disable LuCI autostart and reboot

Connect from the management PC. If the management IP has changed, substitute the current address for `192.168.1.1` throughout this step.

```sh
ssh root@192.168.1.1
```

On the switch, run the following command. SSH will disconnect. Rebooting clears LuCI's RAM mounts on `/usr` and `/www`. It also clears `/tmp`, so wait until after the reboot to transfer the NETGEAR file.

```sh
/etc/init.d/gs750e-luci disable && sync && reboot
```

### 5-2. Check the mounts after reboot

Reconnect from the PC.

```sh
ssh root@192.168.1.1
```

On the switch, run this check.

```sh
awk '$2 == "/usr" || $2 == "/www" { print $2; busy=1 } END { if (busy) exit 1; print "OK" }' /proc/mounts
```

**If you see `OK`**, type `exit` to return to the PC terminal.

**If you see `/usr` or `/www`**, a filesystem is still mounted there. You cannot use this procedure to restore stock firmware in this state. Do not force an unmount. Stop here if `OK` is missing. GS750E-L3 remains installed. To restore a previously enabled LuCI service, run `/etc/init.d/gs750e-luci enable && sync && reboot` on the switch.

### 5-3. Transfer and install the stock firmware

On the PC, run the following commands from the folder containing the extracted NETGEAR file from step 1. Stop if the transfer fails. **Do not use OpenWrt's `factory.bix` here.**

```sh
scp -O GS750E_V1.0.1.8.bix root@192.168.1.1:/tmp/
ssh root@192.168.1.1
```

**Preflight.** Run this block on the switch. It checks the board, release, stock file length and digest, and whether the UI mounts are gone. The `-T -n -F` dry run cannot establish compatibility because the vendor image lacks OpenWrt metadata. Press Enter to cancel if there is any other error or uncertainty. Type `RESTORE` only when ready to write the verified file.

```sh
(
    set -e
    file=/tmp/GS750E_V1.0.1.8.bix
    [ "$(cat /tmp/sysinfo/board_name)" = "netgear,gs750e" ]
    [ "$(cat /rom/etc/gs750e-public)" = "1.0.0-rc1" ]
    [ -f "$file" ] && [ ! -L "$file" ] || exit 1
    [ "$(wc -c < "$file")" -eq 3594262 ]
    [ "$(sha256sum "$file")" = "68de7a697ea9f8ce07b1dba7e61d0c703023e4ec0c225b6bffa22fd93bc4ee02  $file" ]
    awk '$2 == "/usr" || $2 == "/www" { exit 1 }' /proc/mounts
    sysupgrade -T -n -F "$file"
    printf '%s\n' 'GS750E 1.0.1.8 only. Erase OpenWrt and restore NETGEAR? Type RESTORE to proceed.'
    read -r confirm
    [ "$confirm" = RESTORE ]
    sysupgrade -n -F "$file"
)
```

### 5-4. Verify stock firmware and settings after reboot

After `Commencing upgrade`, SSH may report `Connection failed` and disconnect. **Keep power connected and do not repeat the write.** Check the previous stock IP, a DHCP lease matching the MAC on an isolated network, or `192.168.0.239` after a reset. Adjust the PC address if needed. Verify the MAC and **1.0.1.8** in the NETGEAR UI. Set the admin password, reboot from the management UI and sign in again with the new password.

Check ping in both directions between the PC and the endpoint on port 3. Use the IPv6 link-local method from step 4, or use `192.168.0.3/24` on the endpoint if the PC has `192.168.0.2/24`.

If needed, use the stock UI to return to the original vendor version before restoring a compatible backup. Verify VLANs and LAGs before reconnecting parallel links. Remove only the addresses added to the PC and the endpoint for this procedure.

If the switch fails to boot, stop and refer to the [device recovery notes](https://lists.infradead.org/pipermail/lede-commits/2023-January/017035.html).
