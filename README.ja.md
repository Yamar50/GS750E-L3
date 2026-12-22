# GS750E-L3 1.1.0

[English](README.md) · [Releases](https://github.com/Yamar50/GS750E-L3/releases/tag/v1.1.0) · [SHA256SUMS](https://github.com/Yamar50/GS750E-L3/releases/download/v1.1.0/SHA256SUMS) · [ソース一式](https://github.com/Yamar50/GS750E-L3/releases/download/v1.1.0/GS750E-L3-1.1.0-source.tar.zst) · [Build](BUILD.md) · [Licenses](LICENSES.md)

OpenWrtをベースにした非公式ファームウェアです。LuCI、LACP、RSTP、IPv4・IPv6のハードウェア転送に対応します。設定、パスワード、SSH鍵は機器ごとに管理してください。

すでにこの版をお使いの場合は、[ustpd のみ更新](USTPD.ja.md)できます。ファームウェアの再書き込みは不要です。

## インストール

1. [純正ファームウェアからの導入手順](INSTALL.ja.md)で公式OpenWrtを導入し、次の更新ファイルを使います。純正画面に直接アップロードしないでください。
2. [GS750E-L3-1.1.0-sysupgrade.bin](https://github.com/Yamar50/GS750E-L3/releases/download/v1.1.0/GS750E-L3-1.1.0-sysupgrade.bin) · 設定を保持せず更新し、SSHからrootパスワードを設定します。
3. [GS750E-L3-1.1.0-luci.tar.gz](https://github.com/Yamar50/GS750E-L3/releases/download/v1.1.0/GS750E-L3-1.1.0-luci.tar.gz) · [LuCIをRAMから起動](LUCI.ja.md)
4. [VLAN間ルーティングを設定](L3.ja.md)

## GS750E-L3 1.0.0 / RC1 から更新

設定を控え、ほかのLANから隔離し、2番の管理線だけ残します。旧LuCIの自動起動をSSHで無効化して再起動します。

```sh
/etc/init.d/gs750e-luci disable && sync && reboot
```

再起動後に管理PCから転送します。以下の初期IPは現在の管理IPに読み替えてください。

```sh
scp -O GS750E-L3-1.1.0-sysupgrade.bin root@192.168.1.1:/tmp/fw.bin && ssh root@192.168.1.1
```

SSHで次を実行します。設定・鍵は消去されます。マウントや照合で停止したら書き込みを強制しないでください。

```sh
[ "$(cat /tmp/sysinfo/board_name)" = netgear,gs750e ] &&
awk '$2 == "/usr" || $2 == "/www" {exit 1}' /proc/mounts &&
echo "3ab417e4f3b81ce79b6b5a9a706ea38e5d85ff61b666b831c07c526f013d5ca0  /tmp/fw.bin" | sha256sum -c - &&
sysupgrade -T -n /tmp/fw.bin && sysupgrade -n /tmp/fw.bin
```

再起動後は管理PCを `192.168.1.2/24` にして、`ssh root@192.168.1.1` から `passwd` を実行します。鍵変更時は機種とMACを確認してください。`cat /rom/etc/gs750e-public` は `1.1.0` です。

ポート統計の定期Syslog送信は初期状態で無効です。今回の実機確認は設定保持での更新が対象です。純正からの導入と復帰はこの版では再試験していません。

[1.0.0 の資料](legacy/1.0.0/README.ja.md)
