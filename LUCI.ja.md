# GS750E-L3でLuCIを使うための配信元の指定と起動方法

[English](LUCI.md) · [導入手順](INSTALL.ja.md) · [ASIC L3](L3.ja.md)

**GS750E-L3でLuCIを使う場合は、[GS750E-L3-1.0.0-rc1-luci.tar.gz](https://github.com/Yamar50/GS750E-L3/releases/download/v1.0.0-rc1/GS750E-L3-1.0.0-rc1-luci.tar.gz) を展開せず、外部のWebサーバーに置いてください。** フラッシュROMの空き容量が限られるため、起動時に指定のURLからLuCIを取得してRAM上で実行します。**取得できない場合はLuCIなしで起動します。** スイッチの転送機能とSSHは引き続き利用できます。

導入途中で使う公式OpenWrt 24.10.0にはLuCIが含まれているため、この準備は不要です。

配信元は、GS750Eから直接ファイルを取得できるLAN内のNASやPC、またはインターネット上のHTTPSサーバーです。導入後にSSHでrootパスワードを設定し、次のURLを実際のファイルのURLに置き換えて、GS750Eで実行します。

```sh
printf '%s\n' 'https://files.example.org/gs750e/v1.0.0-rc1/GS750E-L3-1.0.0-rc1-luci.tar.gz' > /etc/gs750e-luci.url
/sbin/gs750e-luci-external probe &&
    /etc/init.d/gs750e-luci enable &&
    /etc/init.d/gs750e-luci start
```

```text
配信元のWebサーバー                                     GS750E                     管理PC
GS750E-L3-1.0.0-rc1-luci.tar.gz  ── 起動時に取得 ──▶  SHA-256照合 → RAMでLuCI  ◀── SSH経由でブラウザー
```

配信元はファイルを渡すだけです。LuCIが動くのはGS750Eです。読み込み後に配信元を停止しても、GS750EまたはLuCIを再起動するまでは使えます。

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

## 自動起動の設定例

1. Webサーバーの公開ディレクトリの下に `gs750e/v1.0.0-rc1/GS750E-L3-1.0.0-rc1-luci.tar.gz` を置きます。たとえば公開ディレクトリが `/var/www/html` なら、保存場所は `/var/www/html/gs750e/v1.0.0-rc1/GS750E-L3-1.0.0-rc1-luci.tar.gz` です。サーバー側の自動展開や圧縮変換は無効にします。
2. GS750EへSSHで入り、初回は `passwd` でrootのパスワードを設定します。手動起動していた場合は `/etc/init.d/gs750e-luci stop` を実行します。**手動転送した `/tmp/gs750e-luci.tar.gz` が残っているとURLより優先されます。** 配信元を試す際はそのファイルを別名に移しておきます。
3. 下の `files.example.org` は説明用です。**実際のファイルのURLに置き換えて**、GS750Eで実行します。

このページ冒頭の3つのコマンドを使います。

`probe` は取得とハッシュ照合だけを行います。成功すると `enable` で次回以降の自動起動を登録し、`start` で今すぐ起動します。起動はバックグラウンドで進みます。スイッチにはURLと起動設定が残り、GUI本体はRAMに展開されます。

4. GS750Eで状態を確認します。`Boot enabled` は次回の起動設定、`LuCI ready` は現在の起動完了です。再起動後に両方を再確認します。

```sh
/etc/init.d/gs750e-luci enabled && echo 'Boot enabled'
test -f /tmp/gs750e-luci/ready && echo 'LuCI ready'
logread -e gs750e-luci
```

5. 管理PCのターミナルで次を実行したまま、[LuCI](http://127.0.0.1:18080/cgi-bin/luci/) を開きます。管理IPを変更した場合は読み替えてください。初期設定のHTTPはスイッチ内部の `127.0.0.1:8080` で待ち受けます。配信元のURLとLuCIにログインするURLは別です。

```sh
ssh -N -L 127.0.0.1:18080:127.0.0.1:8080 root@192.168.1.1
```

## 配信元が使えない場合

LuCIの起動を見送り、スイッチ本体の起動と転送は続きます。配信元が後から使えるようになったらSSHで `/etc/init.d/gs750e-luci restart` を実行してください。通信エラーは経路、DNS、時刻、サーバーのログを確認します。ハッシュ不一致は `cat /etc/gs750e-luci.sha256` の値と配信ファイルを照合し、ファイルを入れ直します。

配信サーバーを用意しない場合は管理PCから手動転送できます。自動起動を止めるには `/etc/init.d/gs750e-luci disable`、現在のGUIを停止するには `/etc/init.d/gs750e-luci stop` を使います。

## 配信サーバーなしで手動起動する

先にSSHでスイッチへ入り、`passwd` でrootパスワードを設定してください。ファームウェアと**同じリリース**から `GS750E-L3-1.0.0-rc1-luci.tar.gz` と `SHA256SUMS` を取得し、管理PCでハッシュを照合してから以下を実行します。手動転送では、スイッチが読み込む `/tmp/gs750e-luci.tar.gz` を転送先に指定します。管理IPを変更した場合は読み替えてください。

```sh
scp -O GS750E-L3-1.0.0-rc1-luci.tar.gz root@192.168.1.1:/tmp/gs750e-luci.tar.gz
ssh root@192.168.1.1 '/sbin/gs750e-luci-external probe && /etc/init.d/gs750e-luci start'
ssh -N -L 127.0.0.1:18080:127.0.0.1:8080 root@192.168.1.1
```

最後のSSH接続を維持して[管理画面](http://127.0.0.1:18080/cgi-bin/luci/)を開きます。スイッチのrootアカウントでログインします。開始時には `rpcd` が一時的に再起動します。RAM展開なので再起動後は再転送と起動が必要です。起動状況は `logread -e gs750e-luci` と `/tmp/gs750e-luci/ready` で確認します。停止は `/etc/init.d/gs750e-luci stop` です。

## HTTPSで直接管理する

証明書を `/etc/gs750e-luci.crt`、対応する秘密鍵を `/etc/gs750e-luci.key` に配置します。秘密鍵の権限は0600とし、機器間で共有しないでください。`/etc/gs750e-luci.listen` に管理IPとポート（例 `192.168.1.1:443`）を1行で指定します。管理経路を制限してからサービスを再起動します。
