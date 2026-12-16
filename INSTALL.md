# Install OpenWrt on a GS750E and return to stock

[日本語](INSTALL.ja.md) · [Overview](README.md) · [LuCI](LUCI.md) · [ASIC L3](L3.md) · [Licenses](LICENSES.md)

Install official OpenWrt through the stock firmware’s web interface, then upgrade OpenWrt to GS750E-L3. Follow step 5 only if you want to restore the stock firmware.

| Step | Where | File to use | After reboot |
|---|---|---|---|
| 1. Set the GS750E to stock firmware 1.0.1.8 | Stock firmware web interface | `GS750E_V1.0.1.8.bix` inside the vendor ZIP<br>Obtain the stock firmware from the official NETGEAR website or another trusted source. | Is the GS750E running stock firmware 1.0.1.8? |
| 2. Install official OpenWrt 24.10.0 | Stock firmware web interface | [Official OpenWrt 24.10.0 factory.bix](https://downloads.openwrt.org/releases/24.10.0/targets/realtek/rtl839x/openwrt-24.10.0-realtek-rtl839x-netgear_gs750e-squashfs-factory.bix)<br>[OpenWrt download page and SHA-256 checksums](https://downloads.openwrt.org/releases/24.10.0/targets/realtek/rtl839x/) | Does the bundled LuCI overview show OpenWrt 24.10.0? |
| 3. Upgrade from official OpenWrt to GS750E-L3 | LuCI included with OpenWrt in step 2 | [GS750E-L3-1.0.0-rc1-sysupgrade.bin](https://github.com/Yamar50/GS750E-L3/releases/download/v1.0.0-rc1/GS750E-L3-1.0.0-rc1-sysupgrade.bin) | Does `cat /rom/etc/gs750e-public` over SSH show `1.0.0-rc1`? |
| 4. Verify that you can manage the switch and that it operates normally. | SSH<br>Web interface (only if LuCI is running) | None required | Are settings preserved, and do SSH and forwarding between hosts still work? |
| 5. Restore stock firmware 1.0.1.8 (optional) | SSH on GS750E-L3 | `GS750E_V1.0.1.8.bix` from step 1 | Is stock firmware 1.0.1.8 running again, and does Layer 2 forwarding work between hosts? |

**Official OpenWrt in step 2 includes LuCI.** Use it for the upgrade in step 3 without setting up an external web server. GS750E-L3 does not include LuCI, so connect over SSH after upgrading. For web management, [load the separate LuCI bundle into RAM](LUCI.md).

## Before you start

**Settings will be erased.** Record the model, MAC, firmware version, management IP, VLANs and LAGs. Download a backup using **System → Maintenance → Save Configuration**. Store it privately. Obtain all three files before isolating the switch.

Use a spare unit. Connect one management PC directly to port 2. Remove all other cables including redundant links. Ensure there is no competing route to the management IP. Open the current NETGEAR management address. A factory-default unit without DHCP uses [192.168.0.239](http://192.168.0.239/). Set the PC to `192.168.0.2/24` in that case. Complete any required password change.

Never cut power, disconnect the cable or submit an update twice during flashing. A lost session does not prove the switch rebooted. Verify the same unit after every reboot.

Extract the stock ZIP, then check the files in one directory on the PC. Use `sha256sum` on Linux. Stop on any mismatch.

```sh
shasum -a 256 GS750E_V1.0.1.8.bix openwrt-24.10.0-realtek-rtl839x-netgear_gs750e-squashfs-factory.bix GS750E-L3-1.0.0-rc1-sysupgrade.bin
```

```text
68de7a697ea9f8ce07b1dba7e61d0c703023e4ec0c225b6bffa22fd93bc4ee02  GS750E_V1.0.1.8.bix
c385266b34030527f84c4cdcf6acdbc51cad16fd1e3136cba8552fd076602297  openwrt-24.10.0-realtek-rtl839x-netgear_gs750e-squashfs-factory.bix
386c6b54c8227279dc0b8a47f0d096865e76fcdcb536b41ee98d412076ee12fc  GS750E-L3-1.0.0-rc1-sysupgrade.bin
```

[OpenWrt SHA-256](https://downloads.openwrt.org/releases/24.10.0/targets/realtek/rtl839x/sha256sums) · [GS750E-L3 SHA-256](https://github.com/Yamar50/GS750E-L3/releases/download/v1.0.0-rc1/SHA256SUMS)

## 1. Start from NETGEAR 1.0.1.8

Skip this step if already on 1.0.1.8. The [upstream device notes](https://lists.infradead.org/pipermail/lede-commits/2023-January/017035.html) specify downgrading from 1.0.1.10 or later before the web installation. In the NETGEAR interface, choose **System → Maintenance → Firmware Upgrade → Browse** and select `GS750E_V1.0.1.8.bix`. Click **Apply**. After the reboot verify **1.0.1.8** and the MAC on the home page. Stop if the switch refuses the file.

## 2. Install official OpenWrt

Use **Firmware Upgrade** again, this time selecting `openwrt-24.10.0-realtek-rtl839x-netgear_gs750e-squashfs-factory.bix`. Never upload the GS750E-L3 sysupgrade image here. After the reboot, set the PC to `192.168.1.2/24` with no gateway. Open [LuCI](http://192.168.1.1/). Verify **NETGEAR GS750E** and **OpenWrt 24.10.0** under **Status → Overview**. Keep the older intermediate firmware isolated.

## 3. Upgrade from official OpenWrt to GS750E-L3

Use **System → Backup / Flash Firmware → Flash new firmware image → Flash image…** in LuCI. Select `GS750E-L3-1.0.0-rc1-sysupgrade.bin`. Compare the displayed SHA-256, uncheck **Keep settings and retain the current configuration**, then click **Continue**. Stop on any error or request to force this upgrade.

After the reboot, run `ssh root@192.168.1.1` from the PC. Check the physical unit, MAC and new host key before updating any old SSH trust entry. Run `passwd` on the switch before attaching other devices. The optional RAM UI is loaded separately.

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
- Attach a second isolated endpoint to port 3 with `192.168.1.3/24`. Allow ICMP on that endpoint and run `ping -c 5 192.168.1.3` from the PC. After [HTTP setup and LuCI startup](LUCI.md), open [http://192.168.1.1/](http://192.168.1.1/), log in and check the port status. Reboot the switch, then verify the version, password and L2 traffic again. A manually loaded UI needs to be transferred again.
- For an ASIC test, keep management on port 2. Use separate trusted VLANs on ports 3 and 4 with one endpoint each and a switch gateway in each subnet. Follow the [routing guide](L3.md) and compare hardware counters before and after IPv4 and IPv6 traffic between endpoints. Pinging only the switch cannot demonstrate offload. Disconnect test endpoints afterwards.

### SFP

To check port 49 or 50, keep the management PC on port 2. Insert a gigabit RJ45 SFP module into the slot and move the test endpoint from port 3 to its RJ45 jack. Check the link icon and 1 Gbps full-duplex status in LuCI, then repeat the ping between the two endpoints.

We tested one SFP-GE-T module in each slot in turn on GS750E-L3 1.0.0-rc1. The endpoints used IPv6 link-local addresses for Layer 2 forwarding. Each TCP result is the receiver's throughput over five seconds, measured separately in each direction.

| Slot | Link | Ping (both directions combined) | TCP from SFP endpoint | TCP to SFP endpoint |
|---|---|---|---|---|
| 49 | 1 Gbps full duplex | 20/20 | 927.2 Mbps | 920.5 Mbps |
| 50 | 1 Gbps full duplex | 20/20 | 927.2 Mbps | 923.9 Mbps |

Optical modules, simultaneous use of both slots and ASIC routing through SFP ports remain untested.

## 5. Return to NETGEAR 1.0.1.8

**This operation erases OpenWrt and overrides its metadata check. A wrong image or power failure can make the switch unbootable.** Use only the identified spare GS750E with recovery available. Never use this procedure as a workaround for a failed OpenWrt upgrade. Save any needed OpenWrt settings off the device. Leave only the management PC on port 2.

Transfer the NETGEAR file from step 1. The official OpenWrt factory image is for step 2 only.

```sh
scp -O GS750E_V1.0.1.8.bix root@192.168.1.1:/tmp/
ssh root@192.168.1.1
```

Stop LuCI in the SSH session and check whether its RAM mounts remain.

```sh
cd /
/etc/init.d/gs750e-luci stop
sleep 2
awk '$2 == "/usr" || $2 == "/www" { print $2 }' /proc/mounts
```

**If the check prints nothing, continue to the preflight below.** If it prints `/usr` or `/www`, a process may still be using files from the RAM bundle. Leave the mounts in place and follow these steps.

- Run `/etc/init.d/gs750e-luci disable && sync && reboot` over SSH to restart with LuCI autostart disabled.
- **Rebooting clears the file in `/tmp`.** Once the same GS750E is back, repeat the `scp` and `ssh` commands above to transfer the stock firmware again.
- Repeat the stop and mount check. Abort if a mount remains. If you decide to keep OpenWrt and had LuCI autostart enabled, use `/etc/init.d/gs750e-luci enable` to re-enable it for the next boot.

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

After `Commencing upgrade`, SSH may report `Connection failed` and disconnect. **Keep power connected and do not repeat the write.** In our test the NETGEAR login page returned about two minutes after writing started. Check the previous stock IP, a DHCP lease matching the MAC on an isolated network, or `192.168.0.239` after a reset. Adjust the PC address if needed. Verify the MAC and **1.0.1.8** in the NETGEAR UI. Set the admin password, reboot from the management UI and sign in again with the new password.

Connect a second isolated endpoint to port 3. Give it a different IP on the same subnet as the management PC, for example `192.168.0.3/24` if the PC uses `192.168.0.2/24`. Check ping in both directions between the endpoints.

If needed, use the stock UI to return to the original vendor version before restoring a compatible backup. Verify VLANs and LAGs before reconnecting parallel links. Restore the PC's network settings.

Record all five outcomes without publishing credentials or device identifiers. If the switch fails to boot, stop and refer to the [device recovery notes](https://lists.infradead.org/pipermail/lede-commits/2023-January/017035.html).
