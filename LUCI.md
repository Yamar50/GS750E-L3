# Hosting and starting LuCI for GS750E-L3

[日本語](LUCI.ja.md) · [Install](INSTALL.md) · [ASIC L3](L3.md)

**The switch can fetch the [RC1 LuCI bundle directly from GitHub](https://raw.githubusercontent.com/Yamar50/GS750E-L3/main/bundles/GS750E-L3-1.0.0-rc1-luci.tar.gz).** To host it yourself, serve the same file without unpacking it. To conserve flash space, the switch downloads LuCI at startup and runs it in RAM. **If the download fails, the switch boots without LuCI.** Switching and SSH remain available.

The official OpenWrt 24.10.0 image used during installation includes LuCI and needs no external web server.

**Open [http://192.168.1.1/](http://192.168.1.1/) in your browser.** Substitute the switch's management IP if it has changed. After the one-time HTTP launcher setup, you can sign in without specifying a port, preparing a certificate or keeping an SSH connection open.

HTTP leaves passwords and sessions unencrypted. Limit access to a trusted management LAN. The download URL for the LuCI bundle can still use HTTPS.

```text
File server   → GS750E downloads the bundle, verifies SHA-256 and runs LuCI in RAM
Admin browser → http://management-IP/ → LuCI on the GS750E
```

## 1. Update the RC1 launcher once

The original RC1 image listens only inside the switch. Install this launcher once for both automatic and manual startup. It serves HTTP on port 80 of the management address. No firmware reflash is required.

On your PC, run `ssh root@192.168.1.1`. Set a root password on the switch with `passwd` if you have not already done so. If LuCI is running, stop it with `/etc/init.d/gs750e-luci stop`. The installer refuses to replace customized launchers or override an existing HTTPS listener configuration.

In a second terminal **on your PC**, download the [launcher](https://raw.githubusercontent.com/Yamar50/GS750E-L3/main/gs750e-luci-external) and transfer it with curl and OpenSSH.

```sh
curl -fL https://raw.githubusercontent.com/Yamar50/GS750E-L3/main/gs750e-luci-external -o gs750e-luci-external &&
    scp -O gs750e-luci-external root@192.168.1.1:/tmp/gs750e-luci-external
```

**On the switch over SSH**, check the digest and install only if it matches. If this fails, check the file and firmware version before proceeding.

```sh
echo '2bdf90b99e1bb826913c91dc54002eea3767528eab95881002a3f963b4ef4085  /tmp/gs750e-luci-external' | sha256sum -c - &&
    sh /tmp/gs750e-luci-external install
```

## 2. Set the bundle URL and enable automatic startup

If the switch can access the Internet, run this example as written in its SSH session. No separate hosting PC is required. For a directly attached PC and switch with no Internet access, skip to “Manual startup without a server” below.

To use a NAS or PC on your LAN, replace only the URL. With a web root of `/var/www/html`, for example, place the file at `/var/www/html/gs750e/GS750E-L3-1.0.0-rc1-luci.tar.gz`. Rename any manual upload at `/tmp/gs750e-luci.tar.gz` first because it takes precedence over the URL.

```sh
printf '%s\n' 'https://raw.githubusercontent.com/Yamar50/GS750E-L3/main/bundles/GS750E-L3-1.0.0-rc1-luci.tar.gz' > /etc/gs750e-luci.url
/sbin/gs750e-luci-external probe &&
    /etc/init.d/gs750e-luci enable &&
    /etc/init.d/gs750e-luci start
```

`probe` checks the download and the digest. On success, `enable` registers automatic startup and `start` launches the UI now. Startup briefly restarts `rpcd`.

## 3. Open the management page

Run these commands on the switch. `Boot enabled` confirms future automatic startup. `LuCI ready` confirms the running instance. Look for the management address after `HTTP=` in the log.

```sh
/etc/init.d/gs750e-luci enabled && echo 'Boot enabled'
test -f /tmp/gs750e-luci/ready && echo 'LuCI ready'
logread -e gs750e-luci
```

Open **[http://192.168.1.1/](http://192.168.1.1/)** on your PC and log in as `root` with the password you set. You can close SSH. Verify access again after reboot. The file server can go offline after startup until you restart the switch or the GUI.

The launcher binds only to the first IPv4 address of `lan` at startup. After an IP change, reconnect over SSH at the new address and run `/etc/init.d/gs750e-luci restart` with the bundle available. Binding an IP does not prevent other VLANs from routing to that IP. Block untrusted networks with firewall rules or equivalent isolation.

## Server requirements

- Publish the [GS750E-L3-1.0.0-rc1-luci.tar.gz](https://github.com/Yamar50/GS750E-L3/releases/download/v1.0.0-rc1/GS750E-L3-1.0.0-rc1-luci.tar.gz) unchanged (582,888 bytes). Do not unpack, recompress or transform it. Never publish private keys or backups. The image pins its expected SHA-256.
- Use an HTTP or HTTPS server and a stable direct URL that works without interactive authentication, cookies or an expiring link. Prefer HTTPS for Internet hosts. A NAS needs web serving enabled. A file share alone is insufficient.
- The switch management network needs a route, access to the server port and DNS for names. HTTPS needs a valid hostname, trusted certificate chain and correct time at boot. Testing the URL on the PC alone is insufficient.
- Have the file reachable at startup. The loader allows about 45 seconds from the start of fetching. Each attempt is limited to 15 seconds with up to 5 seconds between network retries. A digest mismatch stops the loader immediately.

## Recovery

If the file is unavailable, the switch continues booting without the GUI. Restore access and run `/etc/init.d/gs750e-luci restart` over SSH. Check routing, DNS, system time and server logs as needed. Compare the hosted file with `cat /etc/gs750e-luci.sha256`. Use `/etc/init.d/gs750e-luci disable` to disable automatic startup or `/etc/init.d/gs750e-luci stop` to stop the GUI now. Manual transfer also works without a web server.

## Manual startup without a server

Complete step 1. From the matching release, download the LuCI bundle and verify it against `SHA256SUMS`. In the download directory **on your PC**, run the following commands. Keep the destination filename unchanged.

```sh
scp -O GS750E-L3-1.0.0-rc1-luci.tar.gz root@192.168.1.1:/tmp/gs750e-luci.tar.gz
ssh root@192.168.1.1 '/sbin/gs750e-luci-external probe && /etc/init.d/gs750e-luci start'
```

Log in as in step 3. A manual upload lives in RAM. Repeat the transfer and startup after reboot. The launcher stays installed.
