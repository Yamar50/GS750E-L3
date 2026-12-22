# GS750E-L3 1.1.0

[日本語](README.ja.md) · [Releases](https://github.com/Yamar50/GS750E-L3/releases/tag/v1.1.0) · [SHA256SUMS](https://github.com/Yamar50/GS750E-L3/releases/download/v1.1.0/SHA256SUMS) · [Source kit](https://github.com/Yamar50/GS750E-L3/releases/download/v1.1.0/GS750E-L3-1.1.0-source.tar.zst) · [Build](BUILD.md) · [Licenses](LICENSES.md)

Unofficial OpenWrt firmware with LuCI, LACP, RSTP and hardware IPv4 and IPv6 routing. Keep configuration, passwords and SSH keys specific to each device.

Already running this release? [Update ustpd separately](USTPD.md) without reflashing the firmware.

## Installation

1. [Follow the installation guide](INSTALL.md) to install official OpenWrt from NETGEAR firmware. Use the following upgrade file only from OpenWrt.
2. [GS750E-L3-1.1.0-sysupgrade.bin](https://github.com/Yamar50/GS750E-L3/releases/download/v1.1.0/GS750E-L3-1.1.0-sysupgrade.bin) · Upgrade without keeping settings and set a root password over SSH.
3. [GS750E-L3-1.1.0-luci.tar.gz](https://github.com/Yamar50/GS750E-L3/releases/download/v1.1.0/GS750E-L3-1.1.0-luci.tar.gz) · [Start LuCI from RAM](LUCI.md)
4. [Configure inter-VLAN routing](L3.md)

## Upgrade from GS750E-L3 1.0.0 or RC1

Record your configuration and isolate the switch with just the management link on port 2. Disable the old LuCI loader in SSH and reboot.

```sh
/etc/init.d/gs750e-luci disable && sync && reboot
```

After reboot, transfer the file from the PC. Substitute the current management IP for the default address.

```sh
scp -O GS750E-L3-1.1.0-sysupgrade.bin root@192.168.1.1:/tmp/fw.bin && ssh root@192.168.1.1
```

Run in SSH. This erases settings and keys. If a mount or compatibility check fails, stop.

```sh
[ "$(cat /tmp/sysinfo/board_name)" = netgear,gs750e ] &&
awk '$2 == "/usr" || $2 == "/www" {exit 1}' /proc/mounts &&
echo "3ab417e4f3b81ce79b6b5a9a706ea38e5d85ff61b666b831c07c526f013d5ca0  /tmp/fw.bin" | sha256sum -c - &&
sysupgrade -T -n /tmp/fw.bin && sysupgrade -n /tmp/fw.bin
```

After reboot use `192.168.1.2/24` on the PC and run `passwd` via `ssh root@192.168.1.1`. Verify the model and MAC before accepting a changed key. Check that `cat /rom/etc/gs750e-public` returns `1.1.0`.

Periodic port statistics logging is disabled by default. Hardware checks used a settings-preserving upgrade. Stock transitions were not repeated on this build.

[1.0.0 archive](legacy/1.0.0/README.md)
