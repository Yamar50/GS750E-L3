# GS750E-L3 1.1.0 · LuCI

[日本語](README.ja.md) · [Releases](https://github.com/Yamar50/GS750E-L3/releases/tag/v1.1.0) · [SHA256SUMS](https://github.com/Yamar50/GS750E-L3/releases/download/v1.1.0/SHA256SUMS) · [Source kit](https://github.com/Yamar50/GS750E-L3/releases/download/v1.1.0/GS750E-L3-1.1.0-source.tar.zst) · [Build](BUILD.md) · [Licenses](LICENSES.md)

[GS750E-L3-1.1.0-luci.tar.gz](https://github.com/Yamar50/GS750E-L3/releases/download/v1.1.0/GS750E-L3-1.1.0-luci.tar.gz)

The loader is built in. Do not install the old 1.0.0 launcher. Set a root password with `passwd` over SSH. Use a trusted management LAN.

## Start once

On your PC run

```sh
scp -O GS750E-L3-1.1.0-luci.tar.gz root@192.168.1.1:/tmp/gs750e-luci.tar.gz &&
ssh root@192.168.1.1 '/sbin/gs750e-luci-external probe && /etc/init.d/gs750e-luci restart'
```

After a few seconds open [http://192.168.1.1/](http://192.168.1.1/) or use your management IP. Rebooting clears the uploaded file.

## Start at boot

Place the same archive on a web server reachable from the switch. Use a direct file URL without an interactive download page. Replace the example address below and run in SSH.

```sh
rm -f /tmp/gs750e-luci.tar.gz
printf '%s\n' 'http://192.168.1.10/GS750E-L3-1.1.0-luci.tar.gz' > /etc/gs750e-luci.url
/sbin/gs750e-luci-external probe &&
/etc/init.d/gs750e-luci enable &&
/etc/init.d/gs750e-luci restart
```

The loader verifies the built-in SHA-256 before mounting. Troubleshoot over SSH with `logread | grep gs750e-luci`.
