# GS750Eを純正ファームウェアからOpenWrtをインストールし、再度純正ファームウェアに戻す手順

[English](INSTALL.md) · [概要](README.ja.md) · [LuCI](LUCI.ja.md) · [ASIC L3](L3.ja.md) · [ライセンス](LICENSES.md)

純正ファームウェアの管理画面で公式OpenWrtを導入し、そのOpenWrtをGS750E-L3にアップグレードします。段階5は純正ファームウェアに戻す場合だけ行います。

| 段階 | 使用する画面 | 使用するファイル | 再起動後の確認 |
|---|---|---|---|
| 1. GS750Eの純正ファームウェアを1.0.1.8にする | 純正ファームウェアのWeb管理画面 | 純正ファームウェア1.0.1.8（`GS750E_V1.0.1.8.bix`）<br>※NETGEARの公式Webサイト等から入手してください。 | 純正ファームウェア1.0.1.8になっているか |
| 2. 公式OpenWrt 24.10.0をインストールする | 純正ファームウェアのWeb管理画面 | [公式OpenWrt 24.10.0 factory.bix](https://downloads.openwrt.org/releases/24.10.0/targets/realtek/rtl839x/openwrt-24.10.0-realtek-rtl839x-netgear_gs750e-squashfs-factory.bix)<br>[OpenWrt公式配布ページ（ファイル一覧・SHA-256）](https://downloads.openwrt.org/releases/24.10.0/targets/realtek/rtl839x/) | 公式OpenWrtに付属のLuCIで、概要画面にOpenWrt 24.10.0と表示されるか |
| 3. 公式OpenWrtからGS750E-L3にアップグレードする | 段階2でインストールした公式OpenWrtのLuCI | [GS750E-L3-1.0.0-sysupgrade.bin](https://github.com/Yamar50/GS750E-L3/releases/download/v1.0.0/GS750E-L3-1.0.0-sysupgrade.bin) | SSHで `cat /rom/etc/gs750e-public` を実行すると `1.0.0-rc1` と表示されるか |
| 4. スイッチの管理や動作が正常に行えるか確認する。 | SSH<br>Web管理画面（LuCIを起動した場合のみ） | （使用しません） | 設定が保持され、SSH接続と端末間の通信ができるか |
| 5. 純正ファームウェア1.0.1.8に戻す（任意） | GS750E-L3のSSH | 段階1の `GS750E_V1.0.1.8.bix` | 純正ファームウェア1.0.1.8に戻り、端末間でL2通信ができるか |

**段階2の公式OpenWrtにはLuCIが含まれています。** 外部Webサーバーを用意せずに、そのままLuCIから段階3の更新を行えます。GS750E-L3にはLuCI本体が含まれていないため、アップグレード後はまずSSHで接続します。Web管理を使う場合は、[別配布のLuCIをRAMに読み込む手順](LUCI.ja.md)に従ってください。

## 準備

- **設定は消去されます。** 純正ファームウェアの管理画面で管理IP、機種、MAC、ファームウェア版、VLANとLAGの構成を控えます。**System → Maintenance → Save Configuration** から設定をPCに保存します。バックアップや鍵を公開しないでください。
- 必要なファイルを先にダウンロードします。管理PCとGS750Eの **2番ポート** を直結するか、両方を同じ隔離LANにつなぎます。L2転送の確認用に別の端末を **3番ポート** につないでおけば、段階5までケーブルの差し替えは不要です。LAGや迂回線など、ループになる配線は外しておきます。
- 現在の管理IPでログインします。工場出荷状態でDHCPサーバーがなければ、純正ファームウェアの管理IPは [192.168.0.239](http://192.168.0.239/) です。初期パスワードの変更を求められたら設定します。
- 管理PCの有線LANに純正用の `192.168.0.2/24` とOpenWrt用の `192.168.1.2/24` をあらかじめ追加しておくと、途中でIPを変更せずに済みます。ゲートウェイの追加は不要です。管理IPやPCのIPが他の機器と重複せず、別のLANやVPNに経路が向いていないことを確認します。
- 各段階で機種とファイルを再確認します。**更新中は電源を切らず、ケーブルも抜かず、二重に送信しません。** 電源断や誤った書き込みで起動できなくなる場合があります。管理画面の切断だけで成否を判断しないでください。

### PCでファイルを照合する

純正ファームウェアのZIPファイルを展開し、3ファイルを同じフォルダーに置きます。次はmacOSの例です。Linuxでは `sha256sum` を使えます。値が異なる場合は書き込まず、配布元を確認してください。

```sh
shasum -a 256 GS750E_V1.0.1.8.bix openwrt-24.10.0-realtek-rtl839x-netgear_gs750e-squashfs-factory.bix GS750E-L3-1.0.0-sysupgrade.bin
```

```text
68de7a697ea9f8ce07b1dba7e61d0c703023e4ec0c225b6bffa22fd93bc4ee02  GS750E_V1.0.1.8.bix
c385266b34030527f84c4cdcf6acdbc51cad16fd1e3136cba8552fd076602297  openwrt-24.10.0-realtek-rtl839x-netgear_gs750e-squashfs-factory.bix
386c6b54c8227279dc0b8a47f0d096865e76fcdcb536b41ee98d412076ee12fc  GS750E-L3-1.0.0-sysupgrade.bin
```

[公式OpenWrtのSHA-256](https://downloads.openwrt.org/releases/24.10.0/targets/realtek/rtl839x/sha256sums) · [GS750E-L3のSHA-256](https://github.com/Yamar50/GS750E-L3/releases/download/v1.0.0/SHA256SUMS)

## 1. 純正ファームウェアを1.0.1.8にする

すでに1.0.1.8なら段階2へ進みます。1.0.1.10以降からのWeb導入では、[OpenWrtの機種別導入情報](https://lists.infradead.org/pipermail/lede-commits/2023-January/017035.html)に従い、先に純正ファームウェア1.0.1.8へ戻します。

1. 純正ファームウェアの管理画面で **System → Maintenance → Firmware Upgrade** を開きます。
2. **Browse** で `GS750E_V1.0.1.8.bix` を選び、**Apply** を押します。
3. 自動再起動後、管理画面にログインし、ホーム画面で **1.0.1.8** と確認します。更新が拒否された場合は止めてください。

## 2. OpenWrt.orgの公式版を導入する

1. 同じ **Firmware Upgrade** 画面で、今度は `openwrt-24.10.0-realtek-rtl839x-netgear_gs750e-squashfs-factory.bix` を選びます。純正ファームウェアの管理画面で `sysupgrade.bin` は使えません。
2. **Apply** を押し、更新と再起動が完了するまで待ちます。管理PCの有線LANに `192.168.1.2/24` が設定されていることを確認します。
3. [192.168.1.1](http://192.168.1.1/) でLuCIにログインします。**Status → Overview** で機種が **NETGEAR GS750E**、ファームウェアが **OpenWrt 24.10.0** であることを確認します。ここでは隔離を保ち、次の更新にだけ使います。

## 3. 公式OpenWrtからGS750E-L3にアップグレードする

正式版1.0.0のファームウェアはRC1と同一です。機器内の識別子は `1.0.0-rc1` のままです。RC1を導入済みの場合、再書き込みは不要です。

1. 公式OpenWrtのLuCIで **System → Backup / Flash Firmware → Flash new firmware image → Flash image…** を開きます。
2. `GS750E-L3-1.0.0-sysupgrade.bin` をアップロードします。表示されたSHA-256を上の値と照合します。
3. **Keep settings and retain the current configuration** のチェックを外し、**Continue** を押します。ここで **Force upgrade** が必要と表示されたら中止します。
4. 再起動後の初期管理はSSHです。管理PCで `ssh root@192.168.1.1` を実行し、スイッチ上で `passwd` を実行します。更新でホスト鍵が変わる場合があります。警告が出たら、接続先の機種、MAC、接続経路を確認してから、その機器の鍵だけを更新してください。

## 4. 動作確認

スイッチのSSHで次を実行します。

```sh
ubus call system board
cat /tmp/sysinfo/board_name
cat /rom/etc/gs750e-public
cat /sys/class/net/lan2/carrier
cat /sys/class/net/lan2/speed
uci get gs750e_onlink.main.enabled
ubus call service list '{"name":"ustpd"}'
```

| 確認項目 | 合格の目安 |
|---|---|
| 機種・版数 | `netgear,gs750e`、`r38580-87b6393560`、`1.0.0-rc1` |
| 管理ポート | `carrier` が `1`。ギガビット対応のPCなら `speed` は `1000` |
| 初期状態 | ASIC経路自動登録は `0`。`ustpd` のインスタンスは `running` が `true`。ブリッジのRSTP有効化は別設定 |
| L2転送 | 3番の端末に `192.168.1.3/24` を設定し、管理PCから `ping -c 5 192.168.1.3` で応答を確認。下記のIPv6でも確認可能 |
| Web管理画面 | [初回のHTTP設定とLuCI起動](LUCI.ja.md)を済ませた場合、[http://192.168.1.1/](http://192.168.1.1/) でログインし、ポートの状態を確認 |
| 再起動 | スイッチで `reboot` を実行。再接続して機種・版数、パスワード、L2転送を再確認。手動起動のLuCIは再転送が必要 |

IPを追加せずにL2転送を確認するには、両端末の有線LANのIPv6リンクローカルアドレスを使います。macOSでは `ifconfig` で `fe80::` から始まるアドレスを調べ、各端末から相手に `ping6 -c 5 fe80::1234%en0` のように送ります。`fe80::1234` は相手のアドレス、`en0` は送信側の有線インターフェース名に置き換えます。端末側でpingの応答を許可してください。

**ASICでの転送を試す場合**は管理用の2番を維持し、3番・4番に独立した試験端末を1台ずつ接続します。別々のVLANとサブネットを用意し、各端末のゲートウェイを対応するスイッチ側IPに設定します。相互通信を許可するVLANだけを[ASIC L3設定](L3.ja.md)で選び、IPv4とIPv6それぞれで端末間通信の前後のASICカウンターを比較します。管理IPへのpingや経路の表示だけでは判定できません。試験用のVLANや経路を変更した場合は元に戻します。

## 5. 純正ファームウェア1.0.1.8に戻す

**この節だけはOpenWrtの設定を破棄し、機種検査を強制的に通す操作を含みます。** 純正ファームウェアにはOpenWrtのメタデータがありません。機種違い、ファイル破損、電源断で起動不能になる恐れがあります。この操作はGS750E-L3から純正ファームウェア1.0.1.8に戻すときだけ行います。必要な設定は先にPCへ保存してください。

### 5-1. LuCIの自動起動を無効にして再起動する

管理PCからSSHで接続します。管理IPを変更している場合は、この段階の `192.168.1.1` を変更後のアドレスに置き換えてください。

```sh
ssh root@192.168.1.1
```

スイッチで次を実行します。再起動するとSSHが切れます。LuCIがRAM上で使用していた `/usr` と `/www` は再起動で解除されます。`/tmp` のファイルも消えるため、純正ファームウェアはまだ転送しません。

```sh
/etc/init.d/gs750e-luci disable && sync && reboot
```

### 5-2. 再起動後にLuCIのマウントが解除されたことを確認する

管理PCから再接続します。

```sh
ssh root@192.168.1.1
```

スイッチで次を実行します。

```sh
awk '$2 == "/usr" || $2 == "/www" { print $2; busy=1 } END { if (busy) exit 1; print "OK" }' /proc/mounts
```

**`OK` と表示されたら** `exit` で管理PCのターミナルに戻ります。

**`/usr` または `/www` が表示されたら**、そのフォルダーに別のファイルシステムが重なったままです。この状態ではこの手順で純正ファームウェアに戻せません。強制的に解除せず、ここで作業を止めてください。`OK` が出ない場合も先に進みません。まだファームウェアはGS750E-L3です。以前のLuCIの自動起動に戻す場合は、スイッチで `/etc/init.d/gs750e-luci enable && sync && reboot` を実行します。

### 5-3. 純正ファームウェアを転送して書き込む

管理PCで、段階1のZIPを展開したフォルダーから次を実行します。転送に失敗した場合は書き込みに進みません。**公式OpenWrtの `factory.bix` は使用しません。**

```sh
scp -O GS750E_V1.0.1.8.bix root@192.168.1.1:/tmp/
ssh root@192.168.1.1
```

**書き込み前の検査**　スイッチのSSHで次のブロックをまとめて実行します。機種、実行中の版、純正ファームウェアのサイズとハッシュ、LuCIのマウント解除を確認します。`-T -n -F` は書き込まない予行です。**強制受理は互換性の証明になりません。** メタデータ欠落以外の異常や対象の疑いがあれば、空のままEnterで中止します。書き込む場合だけ、確認表示の後で `RESTORE` と入力します。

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

### 5-4. 純正ファームウェアの起動と設定の保持を確認する

1. `Commencing upgrade` に続いて `Connection failed` と表示され、SSHが切れる場合があります。**書き込みを再実行せず、電源を維持してください。** 純正ファームウェアの管理画面を開きます。DHCP環境では控えたMACに割り当てられたIPを確認します。DHCPがない初期状態では [192.168.0.239](http://192.168.0.239/) です。
2. 管理画面でMACと **1.0.1.8** を確認します。管理パスワードを設定し、管理画面から再起動します。そのパスワードでもう一度ログインできることを確認します。
3. 3番の端末と管理PCで、段階4のIPv6リンクローカルアドレスを使う方法などで双方向にpingが通ることを確認します。IPv4を使う場合は、例えば管理PCを `192.168.0.2/24`、端末を `192.168.0.3/24` にします。
4. 必要に応じて管理画面から元の版に戻し、互換性のある設定だけを復元します。VLANとLAGを確認するまでは並列の配線を戻しません。最後にPCと端末に今回だけ追加したIPを削除します。

起動しない場合は書き込みを繰り返さず、[機種別の復旧情報](https://lists.infradead.org/pipermail/lede-commits/2023-January/017035.html)を参照してください。初期化ボタンだけではOSは入れ替わりません。
