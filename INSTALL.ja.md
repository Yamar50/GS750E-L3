# GS750Eを純正ファームウェアからOpenWrtをインストールし、再度純正ファームウェアに戻す手順

[English](INSTALL.md) · [概要](README.ja.md) · [LuCI](LUCI.ja.md) · [ASIC L3](L3.ja.md) · [ライセンス](LICENSES.md)

純正ファームウェアの管理画面で公式OpenWrtを導入し、そのOpenWrtをGS750E-L3にアップグレードします。段階5は純正ファームウェアに戻す場合だけ行います。

| 段階 | 使用する画面 | 使用するファイル | 再起動後の確認 |
|---|---|---|---|
| 1. GS750Eの純正ファームウェアを1.0.1.8にする | 純正ファームウェアのWeb管理画面 | 純正ファームウェア1.0.1.8（`GS750E_V1.0.1.8.bix`）<br>※NETGEARの公式Webサイト等から入手してください。 | 純正ファームウェア1.0.1.8になっているか |
| 2. 公式OpenWrt 24.10.0をインストールする | 純正ファームウェアのWeb管理画面 | [公式OpenWrt 24.10.0 factory.bix](https://downloads.openwrt.org/releases/24.10.0/targets/realtek/rtl839x/openwrt-24.10.0-realtek-rtl839x-netgear_gs750e-squashfs-factory.bix)<br>[OpenWrt公式配布ページ（ファイル一覧・SHA-256）](https://downloads.openwrt.org/releases/24.10.0/targets/realtek/rtl839x/) | 公式OpenWrtに付属のLuCIで、概要画面にOpenWrt 24.10.0と表示されるか |
| 3. 公式OpenWrtからGS750E-L3にアップグレードする | 段階2でインストールした公式OpenWrtのLuCI | [GS750E-L3-1.0.0-rc1-sysupgrade.bin](https://github.com/Yamar50/GS750E-L3/releases/download/v1.0.0-rc1/GS750E-L3-1.0.0-rc1-sysupgrade.bin) | SSHで `cat /rom/etc/gs750e-public` を実行すると `1.0.0-rc1` と表示されるか |
| 4. スイッチの管理や動作が正常に行えるか確認する。 | SSH<br>Web管理画面（LuCIを起動した場合のみ） | （使用しません） | 設定が保持され、SSH接続と端末間の通信ができるか |
| 5. 純正ファームウェア1.0.1.8に戻す（任意） | GS750E-L3のSSH | 段階1の `GS750E_V1.0.1.8.bix` | 純正ファームウェア1.0.1.8に戻り、端末間でL2通信ができるか |

**段階2の公式OpenWrtにはLuCIが含まれています。** 外部Webサーバーを用意せずに、そのままLuCIから段階3の更新を行えます。GS750E-L3にはLuCI本体が含まれていないため、アップグレード後はまずSSHで接続します。Web管理を使う場合は、[別配布のLuCIをRAMに読み込む手順](LUCI.ja.md)に従ってください。

## 準備

- **設定は消去されます。** 純正ファームウェアの管理画面で管理IP、機種、MAC、ファームウェア版、VLANとLAGの構成を控えます。**System → Maintenance → Save Configuration** から設定をPCに保存します。バックアップや鍵を公開しないでください。
- ダウンロードを先に済ませます。予備機を使い、管理PCとスイッチの **2番ポート** を1本だけで直結します。LAG・迂回線・上位回線は外します。別のネットワークやVPN経由で同じアドレスへ到達する場合は作業を中止します。
- 現在の管理IPで管理画面を開きます。工場出荷状態でDHCPサーバーがなければ、PCを `192.168.0.2/24` にし、[192.168.0.239](http://192.168.0.239/) に接続します。初期パスワードの変更が求められたら設定します。
- 各段階で機種とファイルを再確認します。**更新中は電源を切らず、ケーブルも抜かず、二重に送信しません。** 電源断や誤った書き込みで起動できなくなる場合があります。管理画面の切断だけで成否を判断しないでください。

### PCでファイルを照合する

純正ファームウェアのZIPファイルを展開し、3ファイルを同じフォルダーに置きます。次はmacOSの例です。Linuxでは `sha256sum` を使えます。値が異なる場合は書き込まず、配布元を確認してください。

```sh
shasum -a 256 GS750E_V1.0.1.8.bix openwrt-24.10.0-realtek-rtl839x-netgear_gs750e-squashfs-factory.bix GS750E-L3-1.0.0-rc1-sysupgrade.bin
```

```text
68de7a697ea9f8ce07b1dba7e61d0c703023e4ec0c225b6bffa22fd93bc4ee02  GS750E_V1.0.1.8.bix
c385266b34030527f84c4cdcf6acdbc51cad16fd1e3136cba8552fd076602297  openwrt-24.10.0-realtek-rtl839x-netgear_gs750e-squashfs-factory.bix
386c6b54c8227279dc0b8a47f0d096865e76fcdcb536b41ee98d412076ee12fc  GS750E-L3-1.0.0-rc1-sysupgrade.bin
```

[公式OpenWrtのSHA-256](https://downloads.openwrt.org/releases/24.10.0/targets/realtek/rtl839x/sha256sums) · [GS750E-L3のSHA-256](https://github.com/Yamar50/GS750E-L3/releases/download/v1.0.0-rc1/SHA256SUMS)

## 1. 純正ファームウェアを1.0.1.8にする

すでに1.0.1.8なら段階2へ進みます。1.0.1.10以降からのWeb導入では、[OpenWrtの機種別導入情報](https://lists.infradead.org/pipermail/lede-commits/2023-January/017035.html)に従い、先に純正ファームウェア1.0.1.8へ戻します。

1. 純正ファームウェアの管理画面で **System → Maintenance → Firmware Upgrade** を開きます。
2. **Browse** で `GS750E_V1.0.1.8.bix` を選び、**Apply** を押します。
3. 自動再起動後、同じ個体にログインし、ホーム画面で **1.0.1.8** と確認します。更新が拒否された場合は止めてください。

## 2. OpenWrt.orgの公式版を導入する

1. 同じ **Firmware Upgrade** 画面で、今度は `openwrt-24.10.0-realtek-rtl839x-netgear_gs750e-squashfs-factory.bix` を選びます。純正ファームウェアの管理画面で `sysupgrade.bin` は使えません。
2. **Apply** を押し、更新と再起動が完了するまで待ちます。管理PCの有線側を `192.168.1.2/24` に変更します。ゲートウェイは不要です。
3. [192.168.1.1](http://192.168.1.1/) でLuCIにログインします。**Status → Overview** で機種が **NETGEAR GS750E**、ファームウェアが **OpenWrt 24.10.0** であることを確認します。ここでは隔離を保ち、次の更新にだけ使います。

## 3. 公式OpenWrtからGS750E-L3にアップグレードする

1. 公式OpenWrtのLuCIで **System → Backup / Flash Firmware → Flash new firmware image → Flash image…** を開きます。
2. `GS750E-L3-1.0.0-rc1-sysupgrade.bin` をアップロードします。表示されたSHA-256を上の値と照合します。
3. **Keep settings and retain the current configuration** のチェックを外し、**Continue** を押します。ここで **Force upgrade** が必要と表示されたら中止します。
4. 再起動後の初期管理はSSHです。管理PCで `ssh root@192.168.1.1` を実行し、スイッチ上で `passwd` を実行します。更新でホスト鍵が変わる場合があります。警告が出たら、接続先の機種とMAC、直結状態を確認してから、その機器の鍵だけを更新してください。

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
| L2転送 | 別の端末を3番に接続し `192.168.1.3/24` を設定。PCから `ping -c 5 192.168.1.3` で応答を確認。端末のICMP許可も確認 |
| Web管理画面 | [初回のHTTP設定とLuCI起動](LUCI.ja.md)を済ませた場合、[http://192.168.1.1/](http://192.168.1.1/) でログインし、ポートの状態を確認 |
| 再起動 | スイッチで `reboot` を実行。再接続して機種・版数、パスワード、L2転送を再確認。手動起動のLuCIは再転送が必要 |

**ASICでの転送を試す場合**は管理用の2番を維持し、3番・4番に独立した試験端末を1台ずつ接続します。別々のVLANとサブネットを用意し、各端末のゲートウェイを対応するスイッチ側IPに設定します。相互通信を許可するVLANだけを[ASIC L3設定](L3.ja.md)で選び、IPv4とIPv6それぞれで端末間通信の前後のASICカウンターを比較します。管理IPへのpingや経路の表示だけでは判定できません。試験後は管理PC以外を外します。

### SFP

49番・50番を使う場合は、管理用の2番をつないだまま、試したいスロットに1GbpsのRJ45モジュールを挿します。上のL2転送の確認で3番に接続した端末を、モジュールのRJ45端子につなぎ替えます。LuCIで該当ポートのアイコンがリンクアップに変わり、1Gbps全二重になることを確認し、もう一度端末間でpingを試してください。

GS750E-L3 1.0.0-rc1で1個のSFP-GE-Tを49番と50番に順に挿し、IPv6リンクローカルアドレスでL2転送を確認しました。TCPの数値は各方向を別々に5秒間測った受信速度です。

| スロット | リンク | ping（両方向合計） | TCP（SFP側から送信） | TCP（SFP側で受信） |
|---|---|---|---|---|
| 49番 | 1Gbps全二重 | 20/20 | 927.2 Mbps | 920.5 Mbps |
| 50番 | 1Gbps全二重 | 20/20 | 927.2 Mbps | 923.9 Mbps |

光モジュール、両スロットの同時使用、SFP経由のASICルーティングは未検証です。

## 5. 純正ファームウェア1.0.1.8に戻す

**この節だけはOpenWrtの設定を破棄し、機種検査を強制的に通す操作を含みます。** 純正ファームウェアにはOpenWrtのメタデータがありません。機種違い、ファイル破損、電源断で起動不能になる恐れがあります。復旧手段を確保した予備のGS750Eでだけ実行します。更新時のエラー回避や他の機種・別の版には使用しないでください。

1. 必要なOpenWrt設定をPCへ退避します。PCと2番の直結だけに戻します。管理PCから次の手順で、ZIPから取り出した純正ファームウェアをRAMへ送ります。**公式OpenWrtの `factory.bix` は純正ファームウェアへの復帰用ではありません。**

```sh
scp -O GS750E_V1.0.1.8.bix root@192.168.1.1:/tmp/
ssh root@192.168.1.1
```

2. スイッチのSSHでRAM版LuCIを停止し、次のコマンドでマウントが残っていないか確認します。

```sh
cd /
/etc/init.d/gs750e-luci stop
sleep 2
awk '$2 == "/usr" || $2 == "/www" { print $2 }' /proc/mounts
```

**何も表示されなければ、下の書き込み前の検査に進みます。** `/usr` または `/www` が表示された場合は、他のプロセスがRAM上のファイルを使用している可能性があります。強制的にアンマウントせず、次の操作を行います。

- SSHで `/etc/init.d/gs750e-luci disable && sync && reboot` を実行し、LuCIの自動起動を無効にして再起動します。
- **再起動で `/tmp` のファイルは消えます。** 同じGS750Eが起動したら、この段階の最初の `scp` と `ssh` をもう一度実行し、純正ファームウェアを再転送します。
- 上の停止・確認コマンドを再実行します。まだマウントが残る場合は書き込みを中止します。復帰を中止してOpenWrtを使い続ける場合、以前から自動起動していたLuCIは `/etc/init.d/gs750e-luci enable` で次回起動から有効に戻せます。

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

3. 書き込み開始後に `Commencing upgrade` に続いて `Connection failed` と表示され、SSHが切れる場合があります。**書き込みを再実行せず、電源を維持してください。** 試験では書き込み開始から純正のログイン画面が開くまで約2分かかりました。純正ファームウェアで使用していた管理IP、隔離したDHCP環境なら同じMACのリース、初期状態なら `192.168.0.239` を確認します。必要に応じてPCを `192.168.0.2/24` に戻します。
4. 純正ファームウェアの管理画面にログインし、同じMACと **1.0.1.8** を確認します。管理パスワードを設定し、管理画面から再起動します。設定したパスワードでもう一度ログインできることを確認します。
5. 3番に別の端末を1台つなぎ、管理PCと同じサブネットの別のIPを設定します。例えば管理PCが `192.168.0.2/24` なら、端末を `192.168.0.3/24` にします。端末間で双方向にpingが通ることを確認します。
6. 元の純正ファームウェアが別のバージョンであれば、必要に応じて管理画面から元の版に戻し、互換性のある設定だけを復元します。VLANとLAGを確認するまでは並列の配線を戻しません。最後にPCのIP設定も作業前の状態に戻します。

起動しない場合は書き込みを繰り返さず、[機種別の復旧情報](https://lists.infradead.org/pipermail/lede-commits/2023-January/017035.html)を参照してください。初期化ボタンだけではOSは入れ替わりません。

## 試験記録

| 項目 | 結果・備考 |
|---|---|
| 1. 純正ファームウェア1.0.1.8の確認 | |
| 2. 公式OpenWrtの機種・版数 | |
| 3. GS750E-L3の版数・SHA-256 | |
| 4. L2・LuCI・再起動・必要に応じてIPv4/IPv6 ASIC転送 | |
| 5. 純正ファームウェアへの復帰・再起動後の設定保持・L2転送・PC設定復元 | |

公開時はMAC、シリアル、個別のネットワーク設定や認証情報を含めないでください。
