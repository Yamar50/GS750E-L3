# GS750E-L3 1.1.0 · LuCI

[English](README.md) · [Releases](https://github.com/Yamar50/GS750E-L3/releases/tag/v1.1.0) · [SHA256SUMS](https://github.com/Yamar50/GS750E-L3/releases/download/v1.1.0/SHA256SUMS) · [ソース一式](https://github.com/Yamar50/GS750E-L3/releases/download/v1.1.0/GS750E-L3-1.1.0-source.tar.zst) · [Build](BUILD.md) · [Licenses](LICENSES.md)

[GS750E-L3-1.1.0-luci.tar.gz](https://github.com/Yamar50/GS750E-L3/releases/download/v1.1.0/GS750E-L3-1.1.0-luci.tar.gz)

起動処理は本体に入っています。1.0.0用のスクリプトを上書きしないでください。SSHで `passwd` を実行し、信頼できる管理LANを使用します。

## 一度だけ使う

管理PCで実行します。

```sh
scp -O GS750E-L3-1.1.0-luci.tar.gz root@192.168.1.1:/tmp/gs750e-luci.tar.gz &&
ssh root@192.168.1.1 '/sbin/gs750e-luci-external probe && /etc/init.d/gs750e-luci restart'
```

数秒後に [http://192.168.1.1/](http://192.168.1.1/) を開きます。管理IPを変更した場合は読み替えます。再起動でRAMのファイルは消えます。

## 自動起動

同じファイルを管理LANのWebサーバーに置きます。ログインやダウンロード画面が挟まらないURLを使います。次の例は配信元を `192.168.1.10` とした場合です。SSHで実行します。

```sh
rm -f /tmp/gs750e-luci.tar.gz
printf '%s\n' 'http://192.168.1.10/GS750E-L3-1.1.0-luci.tar.gz' > /etc/gs750e-luci.url
/sbin/gs750e-luci-external probe &&
/etc/init.d/gs750e-luci enable &&
/etc/init.d/gs750e-luci restart
```

起動前に本体内のSHA-256と照合します。取得できないときはSSHで `logread | grep gs750e-luci` を確認してください。
