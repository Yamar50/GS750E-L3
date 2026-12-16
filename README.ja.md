**[編集用ソース一式 / Editable source](openwrt-gs750e-project.tar.gz)** · [GitHub Releases](https://github.com/Yamar50/openwrt-gs750e/releases)

# NETGEAR GS750E 向け OpenWrt

[English](README.md) · **日本語** · [v1.0.0-rc1 をダウンロード](https://github.com/Yamar50/openwrt-gs750e/releases/tag/v1.0.0-rc1) · [ビルド方法](BUILD.md)

GS750EのスイッチASIC（RTL8393M）を使って、信頼するVLAN間でIPv4とIPv6を転送する非公式版です。OpenWrt `r38580-87b6393560` と Linux `6.18.64` を使用します。

**実機試験前のリリース候補です。** 開発中に各機能をGS750Eで確認しました。今回配布するイメージはオフライン検査まで完了しています。予備機と隔離した管理用回線を用意し、復旧方法を確認してから試してください。NETGEARおよびOpenWrtプロジェクトによる公式配布物ではありません。無保証です。

| 機能 | 動作 |
| --- | --- |
| ASICルーティング | 指定VLANで解決済みのIPv4・IPv6近隣をホスト経路として登録します。初期設定は無効です。 |
| LACP | 制御フレームを指定の物理ポートから送信する修正と、LAG内のマルチキャスト登録重複を処理する修正を含みます。 |
| RSTP | ブリッジ、ポート、LAGごとの状態確認と設定、経路変更時の学習表更新に対応します。冗長線は設定確認後に接続してください。 |
| LuCI | 追加ファイルをRAMで動かします。ASIC経路表、転送カウンター、RSTP、ポート状態、メモリーとストレージを確認できます。 |
| ログ | OpenWrtの通常のログ機能を使えます。ポート統計の定期送信機能は含めていません。外部送信先も未設定です。 |

銅線ポート1〜48を使用してください。SFPの49・50番は検証対象外です。ASICを通る通信にはCPUのファイアウォール規則が適用されない場合があります。相互通信を許可できるVLANだけを対象にしてください。NATやファイアウォールの高速化は対象外です。

## 導入手順

**配布する `sysupgrade.bin` はOpenWrt専用です。純正の更新画面には入れないでください。** 作業前に設定を別の機器にバックアップし、復旧用イメージを確保します。管理PCとの直結ケーブル1本だけにして、PCには `192.168.1.1` と同じサブネットの別の固定IPを設定します。初期アドレスへの別経路がないことを確認してください。

1. 純正からは[上流のGS750E導入手順](https://lists.infradead.org/pipermail/lede-commits/2023-January/017035.html)に従います。開発時は純正1.0.1.8から[公式OpenWrt 24.10.0のfactory.bix](https://downloads.openwrt.org/releases/24.10.0/targets/realtek/rtl839x/openwrt-24.10.0-realtek-rtl839x-netgear_gs750e-squashfs-factory.bix)を一時的に導入しました。[公式のSHA-256一覧](https://downloads.openwrt.org/releases/24.10.0/targets/realtek/rtl839x/sha256sums)と照合してください。すでに互換性のあるOpenWrtが動作していれば次へ進みます。
2. [リリース](https://github.com/Yamar50/openwrt-gs750e/releases/tag/v1.0.0-rc1)から本体と `SHA256SUMS` を取得します。管理PCで以下を実行します。macOSの場合は `sha256sum -c` の箇所を `shasum -a 256 -c` に置き換えます。

```sh
grep '  openwrt-gs750e-1.0.0-rc1-sysupgrade.bin$' SHA256SUMS | sha256sum -c - &&
scp -O openwrt-gs750e-1.0.0-rc1-sysupgrade.bin root@192.168.1.1:/tmp/gs750e.bin
ssh root@192.168.1.1
```

3. スイッチで以下を実行します。機種が `netgear,gs750e` であり、転送後のSHA-256が配布値と一致し、形式検査に通ることを確認してください。エラー時に強制更新しないでください。

```sh
cat /tmp/sysinfo/board_name
sha256sum /tmp/gs750e.bin
sysupgrade -T /tmp/gs750e.bin
```

4. 以下を実行すると**認証情報を含む設定が初期化されます**。再起動が完了するまで電源を切らないでください。

```sh
[ "$(cat /tmp/sysinfo/board_name)" = netgear,gs750e ] && sysupgrade -T /tmp/gs750e.bin && sysupgrade -n /tmp/gs750e.bin
```

再接続時に新しいSSHホスト鍵を確認し、他のケーブルをつなぐ前に `passwd` で固有のrootパスワードを設定してください。`cat /etc/gs750e-public` が `1.0.0-rc1` と表示されればこの版です。設定は必要な項目だけ復元します。[LuCIとASICルーティングの使い方](OPERATE.md)へ進んでください。

OpenWrtが起動する場合は、GS750E対応の既知のOpenWrt用sysupgradeイメージを検査して戻せます。純正イメージやfactoryファイルをsysupgradeに渡さないでください。起動しないときは上流の機種別復旧手順を確認してください。

## ソースとライセンス

リリースの **source.tar.zst** に上流ソースと依存ソースを同梱します。GitHubが自動生成するZIPにはこれらのアーカイブが含まれません。[ビルド方法](BUILD.md)、[ライセンス](LICENSES.md)、[第三者の権利表示](THIRD-PARTY-NOTICES.txt)を参照してください。開発にはOpenAI Codexを使用しました。
