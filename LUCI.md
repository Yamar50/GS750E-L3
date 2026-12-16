# Hosting and starting LuCI for GS750E-L3

[日本語](LUCI.ja.md) · [Install](INSTALL.md) · [ASIC L3](L3.md)

**To use LuCI with GS750E-L3, place [GS750E-L3-1.0.0-rc1-luci.tar.gz](https://github.com/Yamar50/GS750E-L3/releases/download/v1.0.0-rc1/GS750E-L3-1.0.0-rc1-luci.tar.gz) on an external web server without unpacking it.** To conserve flash space, the switch downloads LuCI at startup and runs it in RAM. **If the download fails, the switch boots without LuCI.** Switching and SSH remain available.

The official OpenWrt 24.10.0 image used during installation includes LuCI and needs no external web server.

Use a NAS or PC on the LAN, or an HTTPS server on the Internet that the GS750E can reach directly. After installation, set the root password over SSH. Substitute the direct download URL below and run these commands on the switch.

```sh
printf '%s\n' 'https://files.example.org/gs750e/v1.0.0-rc1/GS750E-L3-1.0.0-rc1-luci.tar.gz' > /etc/gs750e-luci.url
/sbin/gs750e-luci-external probe &&
    /etc/init.d/gs750e-luci enable &&
    /etc/init.d/gs750e-luci start
```

```text
Web server                                      GS750E                                 Admin PC
GS750E-L3-1.0.0-rc1-luci.tar.gz  ── fetch ──▶  verify SHA-256 → run LuCI in RAM  ◀── browser via SSH
```

The server only serves a static file. Once loaded, the GUI runs locally until LuCI or the switch restarts. Hosting it requires no PHP, SSH or database on the server, and no inbound Internet access to the switch.

## Server requirements

- Publish the [GS750E-L3-1.0.0-rc1-luci.tar.gz](https://github.com/Yamar50/GS750E-L3/releases/download/v1.0.0-rc1/GS750E-L3-1.0.0-rc1-luci.tar.gz) unchanged (582,888 bytes). Do not unpack, recompress or transform it. Never publish private keys or backups. The image pins its expected SHA-256.
- Use an HTTP or HTTPS server and a stable direct URL that works without interactive authentication, cookies or an expiring link. Prefer HTTPS for Internet hosts. A NAS needs web serving enabled. A file share alone is insufficient.
- The switch management network needs a route, access to the server port and DNS for names. HTTPS needs a valid hostname, trusted certificate chain and correct time at boot. Testing the URL on the PC alone is insufficient.
- Have the file reachable at startup. The loader allows about 45 seconds from the start of fetching. Each attempt is limited to 15 seconds with up to 5 seconds between network retries. A digest mismatch stops the loader immediately.

## Configure once

Place the file at `gs750e/v1.0.0-rc1/GS750E-L3-1.0.0-rc1-luci.tar.gz` under the server's web root. For example, with `/var/www/html` as the root the full path is `/var/www/html/gs750e/v1.0.0-rc1/GS750E-L3-1.0.0-rc1-luci.tar.gz`.

Log in over SSH and use `passwd` to set the root password. Stop any running UI with `/etc/init.d/gs750e-luci stop`. Rename any manually uploaded `/tmp/gs750e-luci.tar.gz` first, since that file takes priority over the URL. Replace the example URL with your own. Run on the switch.

Use the commands at the top of this page.

The probe downloads and verifies the file before enabling automatic startup and starting the service now. Check both boot enablement and actual readiness on the switch, then check them again after a reboot.

```sh
/etc/init.d/gs750e-luci enabled && echo 'Boot enabled'
test -f /tmp/gs750e-luci/ready && echo 'LuCI ready'
logread -e gs750e-luci
```

On your PC, keep the following connection open and visit [LuCI](http://127.0.0.1:18080/cgi-bin/luci/). Substitute the management IP if changed. The download URL and the login URL are separate.

```sh
ssh -N -L 127.0.0.1:18080:127.0.0.1:8080 root@192.168.1.1
```

## Recovery

If the file is unavailable, the switch continues booting without the GUI. Restore access and run `/etc/init.d/gs750e-luci restart` over SSH. Check routing, DNS, system time and server logs as needed. Compare the hosted file with `cat /etc/gs750e-luci.sha256`. Use `/etc/init.d/gs750e-luci disable` to disable automatic startup or `/etc/init.d/gs750e-luci stop` to stop the GUI now. Manual transfer also works without a web server.

## Manual startup without a server

Set the switch's root password with `passwd` first. Download `GS750E-L3-1.0.0-rc1-luci.tar.gz` and `SHA256SUMS` from the **same release** as the firmware. On your computer, compare the digest against the list. For manual uploads, use the exact destination path `/tmp/gs750e-luci.tar.gz`. Replace the default management address if you changed it.

```sh
scp -O GS750E-L3-1.0.0-rc1-luci.tar.gz root@192.168.1.1:/tmp/gs750e-luci.tar.gz
ssh root@192.168.1.1 '/sbin/gs750e-luci-external probe && /etc/init.d/gs750e-luci start'
ssh -N -L 127.0.0.1:18080:127.0.0.1:8080 root@192.168.1.1
```

Keep the last command running and open [LuCI over SSH](http://127.0.0.1:18080/cgi-bin/luci/). Login uses the switch's root account. Starting the UI briefly restarts `rpcd`. The bundle lives in RAM, so repeat the transfer and start after reboot. To diagnose startup, check `logread -e gs750e-luci` and `/tmp/gs750e-luci/ready`. Stop the UI with `/etc/init.d/gs750e-luci stop`.

## Direct HTTPS access

For direct HTTPS access, supply a dedicated matching certificate and key in `/etc/gs750e-luci.crt` and `/etc/gs750e-luci.key` (private key mode 0600). Put the management IPv4 address and port, e.g. `192.168.1.1:443`, in `/etc/gs750e-luci.listen`. Restrict management access before restarting the service. Never share a private key between switches.
