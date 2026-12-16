# GS750E-L3でLuCIを使うための配信元の指定と起動方法

[English](LUCI.md) · [導入手順](INSTALL.ja.md) · [ASIC L3](L3.ja.md)

**LuCIの配信元には、[GitHub上のRC1用ファイル](https://raw.githubusercontent.com/Yamar50/GS750E-L3/main/bundles/GS750E-L3-1.0.0-rc1-luci.tar.gz)をそのまま指定できます。** 自分で配信する場合は、このファイルを展開せずWebサーバーに置きます。フラッシュROMの空き容量が限られるため、起動時に指定のURLからLuCIを取得してRAM上で実行します。**取得できない場合はLuCIなしで起動します。** スイッチの転送機能とSSHは引き続き利用できます。

導入途中で使う公式OpenWrt 24.10.0にはLuCIが含まれているため、この準備は不要です。

**管理画面は [http://192.168.1.1/](http://192.168.1.1/) で開きます。** 管理IPを変更した場合は、そのアドレスに読み替えてください。初回にHTTP用の起動スクリプトを設定すると、以降はブラウザーだけでログインできます。ポート番号の入力や証明書の準備は不要です。

管理画面はHTTPで、パスワードやセッションは暗号化されません。信頼できる管理LANだけからアクセスを許可してください。LuCIの配信元にはHTTPSのURLも使えます。

```text
配信元のWebサーバー → GS750Eがファイルを取得・照合してRAM上で起動
管理PCのブラウザー  → http://管理IP/ → GS750EのLuCI
```

## 1. RC1の起動スクリプトを更新する（初回のみ）

RC1の配布イメージに入っている起動スクリプトは、スイッチ内部からの接続だけを受け付けます。次の操作で管理IPのHTTP（80番）に変更します。ファームウェアの再書き込みは不要です。自動起動と手動起動のどちらでも、この設定を先に行います。

**管理PCで** `ssh root@192.168.1.1` を実行し、まだrootパスワードを設定していなければスイッチで `passwd` を実行します。すでにLuCIが動いている場合は `/etc/init.d/gs750e-luci stop` で停止します。既存のHTTPS待受設定や独自の起動スクリプトは自動で上書きしません。

**管理PCの別のターミナルで** [起動スクリプト](https://raw.githubusercontent.com/Yamar50/GS750E-L3/main/gs750e-luci-external)を取得し、転送します。次の例はcurlとOpenSSHを使います。

```sh
curl -fL https://raw.githubusercontent.com/Yamar50/GS750E-L3/main/gs750e-luci-external -o gs750e-luci-external &&
    scp -O gs750e-luci-external root@192.168.1.1:/tmp/gs750e-luci-external
```

**スイッチのSSH画面で** SHA-256を照合し、一致した場合だけインストールします。失敗したら先に進まず、ファイルと版を確認してください。

```sh
echo '2bdf90b99e1bb826913c91dc54002eea3767528eab95881002a3f963b4ef4085  /tmp/gs750e-luci-external' | sha256sum -c - &&
    sh /tmp/gs750e-luci-external install
```

## 2. 配信元を指定し、自動起動を有効にする

GS750Eからインターネットに接続できる場合は、次の例をそのままスイッチのSSH画面で実行できます。配信用のPCは不要です。初期IPのままPCと直結していて外部に接続できない場合は、下の「配信サーバーなしで手動起動する」に進んでください。

LAN内のNASやPCから配信する場合は、例のURLだけを置き換えます。公開ディレクトリが `/var/www/html` なら、例えば `/var/www/html/gs750e/GS750E-L3-1.0.0-rc1-luci.tar.gz` に置きます。手動転送した `/tmp/gs750e-luci.tar.gz` があるとURLより優先されるので、先に別名に変更してください。

```sh
printf '%s\n' 'https://raw.githubusercontent.com/Yamar50/GS750E-L3/main/bundles/GS750E-L3-1.0.0-rc1-luci.tar.gz' > /etc/gs750e-luci.url
/sbin/gs750e-luci-external probe &&
    /etc/init.d/gs750e-luci enable &&
    /etc/init.d/gs750e-luci start
```

`probe` は取得とSHA-256照合を行います。成功すると `enable` が次回以降の自動起動を登録し、`start` が今回の起動を開始します。起動時に `rpcd` が一時的に再起動します。

## 3. ブラウザーで開く

スイッチで次を実行します。`Boot enabled` は次回の自動起動、`LuCI ready` は今回の起動完了を示します。ログの `HTTP=` に続く管理IPを確認します。

```sh
/etc/init.d/gs750e-luci enabled && echo 'Boot enabled'
test -f /tmp/gs750e-luci/ready && echo 'LuCI ready'
logread -e gs750e-luci
```

管理PCのブラウザーで **[http://192.168.1.1/](http://192.168.1.1/)** を開き、`root` と設定したパスワードでログインします。SSHは終了できます。再起動後も同じURLで開けることを確認してください。読み込み後に配信元を停止しても、次にスイッチまたはLuCIを再起動するまで使えます。

起動時に `lan` の先頭のIPv4アドレスだけで待ち受けます。管理IPが変わったときは新しいIPへSSHで接続し、配信元に到達できる状態で `/etc/init.d/gs750e-luci restart` を実行してください。管理IPでの待受だけでは他のVLANからのアクセスは制限できません。信頼できないネットワークからの経路はファイアウォールなどで遮断してください。

## 配信元の要件

| 項目 | 必要な条件 |
|---|---|
| 配信機能 | 静的ファイルをHTTPまたはHTTPSで配信できること。NASはWebサーバー機能を有効にします。SMB共有だけでは取得できません。外部公開にはHTTPSを使います。 |
| 置くファイル | [GS750E-L3-1.0.0-rc1-luci.tar.gz](https://github.com/Yamar50/GS750E-L3/releases/download/v1.0.0-rc1/GS750E-L3-1.0.0-rc1-luci.tar.gz) 1個です。582,888バイトのまま、展開・再圧縮せずに置きます。スイッチに登録されたSHA-256と一致する必要があります。 |
| URL | ブラウザーのログインやCookieを要求せず、直接ファイルを返す固定URL。共有ページ、期限付きリンク、HTMLのダウンロード画面は避けます。パスワードやトークンはURLに書きません。 |
| 経路 | **GS750Eの管理IPから**配信元へ到達できること。サブネット外ならゲートウェイまたは経路、ホスト名ならDNS、宛先ポートへの通信許可が必要です。管理PCでの閲覧だけでは判定できません。 |
| HTTPS | URLのホスト名に合った証明書と、GS750Eが信頼するCAまでの証明書チェーン、証明書の有効期間内のシステム時刻が必要です。起動直後の時刻同期にも注意してください。 |
| 起動時の可用性 | 取得処理の開始から約45秒が再試行の上限です。1回の取得は最大15秒、通信エラー時は最長5秒間隔で再試行します。ハッシュ不一致では即座に中止します。 |

配信元にSSH、PHP、データベース、LuCI自体のインストールは不要です。GS750Eへのインターネットからの着信許可も不要です。配置するのは配布ファイルだけにし、鍵や設定バックアップを置かないでください。

## 配信元が使えない場合

LuCIの起動を見送り、スイッチ本体の起動と転送は続きます。配信元が後から使えるようになったらSSHで `/etc/init.d/gs750e-luci restart` を実行してください。通信エラーは経路、DNS、時刻、サーバーのログを確認します。ハッシュ不一致は `cat /etc/gs750e-luci.sha256` の値と配信ファイルを照合し、ファイルを入れ直します。

配信サーバーを用意しない場合は管理PCから手動転送できます。自動起動を止めるには `/etc/init.d/gs750e-luci disable`、現在のGUIを停止するには `/etc/init.d/gs750e-luci stop` を使います。

## 配信サーバーなしで手動起動する

1の設定を済ませ、ファームウェアと同じリリースのLuCIファイルを `SHA256SUMS` と照合します。ファイルを保存したディレクトリで、**管理PCから** 次を実行します。転送先のファイル名は変更しないでください。

```sh
scp -O GS750E-L3-1.0.0-rc1-luci.tar.gz root@192.168.1.1:/tmp/gs750e-luci.tar.gz
ssh root@192.168.1.1 '/sbin/gs750e-luci-external probe && /etc/init.d/gs750e-luci start'
```

起動後は3と同じURLでログインします。手動転送したファイルはRAM上にあるため、スイッチの再起動後は転送と起動をやり直します。起動スクリプトの再インストールは不要です。
