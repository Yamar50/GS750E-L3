# GS750E-L3 — OpenWrtでNETGEAR GS750EをL3スイッチにする

[English](README.md) · **日本語** · [編集用ソース](openwrt-gs750e-project.tar.gz) · [v1.0.0-rc1](https://github.com/Yamar50/GS750E-L3/releases/tag/v1.0.0-rc1) · [導入から純正ファームウェアへの復帰まで](INSTALL.ja.md)

GS750E-L3は、NETGEAR GS750E用の非公式ファームウェアです。スイッチのASIC（RTL8393M）を使って、信頼するVLAN間でIPv4とIPv6を転送します。OpenWrt `r38580-87b6393560` と Linux `6.18.64` を使用します。

## LuCIの置き場所と配信元の指定方法

**GS750E-L3でLuCIを使う場合は、[GS750E-L3-1.0.0-rc1-luci.tar.gz](https://github.com/Yamar50/GS750E-L3/releases/download/v1.0.0-rc1/GS750E-L3-1.0.0-rc1-luci.tar.gz) を展開せず、外部のWebサーバーに置いてください。** フラッシュROMの空き容量が限られるため、起動時に指定のURLからLuCIを取得してRAM上で実行します。**取得できない場合はLuCIなしで起動します。** スイッチの転送機能とSSHは引き続き利用できます。

導入途中で使う公式OpenWrt 24.10.0にはLuCIが含まれているため、この準備は不要です。

配信元は、GS750Eから直接ファイルを取得できるLAN内のNASやPC、またはインターネット上のHTTPSサーバーです。導入後にSSHでrootパスワードを設定し、次のURLを実際のファイルのURLに置き換えて、GS750Eで実行します。

```sh
printf '%s\n' 'https://files.example.org/gs750e/v1.0.0-rc1/GS750E-L3-1.0.0-rc1-luci.tar.gz' > /etc/gs750e-luci.url
/sbin/gs750e-luci-external probe &&
    /etc/init.d/gs750e-luci enable &&
    /etc/init.d/gs750e-luci start
```

[配信元の要件・配置例・ブラウザーでの開き方](LUCI.ja.md) · [ASIC L3ルーティングの設定と確認](L3.ja.md)

## 純正ファームウェアからGS750E-L3を導入する

**純正ファームウェア → 公式OpenWrt → GS750E-L3** の順に進めます。各段階で設定が初期化されます。先に設定をPCに保存し、管理PCと2番ポートの直結1本だけにしてください。

| 段階 | 使用する画面とファイル |
|---|---|
| 1 | 管理画面から純正ファームウェア1.0.1.8に更新します。すでに同じ版なら省略します。<br>※NETGEARの公式Webサイト等から入手してください。 |
| 2 | 純正ファームウェアの管理画面から [OpenWrt.orgの24.10.0 factory.bix](https://downloads.openwrt.org/releases/24.10.0/targets/realtek/rtl839x/openwrt-24.10.0-realtek-rtl839x-netgear_gs750e-squashfs-factory.bix) を入れます。<br>[OpenWrt公式配布ページ（ファイル一覧・SHA-256）](https://downloads.openwrt.org/releases/24.10.0/targets/realtek/rtl839x/) |
| 3 | 公式OpenWrtのLuCIから [GS750E-L3-1.0.0-rc1-sysupgrade.bin](https://github.com/Yamar50/GS750E-L3/releases/download/v1.0.0-rc1/GS750E-L3-1.0.0-rc1-sysupgrade.bin) を適用します。**Keep settings は外します。** |
| 4 | SSHで `passwd` を実行し、版数、端末間通信、管理画面、再起動後の動作を確認します。 |
| 5 | 純正ファームウェアに戻す場合は、段階1のファイルを使用します。 |

**作業前に[画面操作・照合値・動作確認・純正ファームウェアへの復帰の手順書](INSTALL.ja.md)をお読みください。** 純正ファームウェアの管理画面に `sysupgrade.bin` は投入できません。更新中は電源を切らないでください。

## 主な機能

| 機能 | 動作 |
| --- | --- |
| ASICルーティング | 指定VLANで解決済みのIPv4・IPv6近隣をホスト経路として登録します。初期設定は無効です。 |
| LACP | 制御フレームを指定の物理ポートから送信する修正と、LAG内のマルチキャスト登録重複を処理する修正を含みます。 |
| RSTP | ブリッジ、ポート、LAGごとの状態確認と設定、経路変更時の学習表更新に対応します。冗長線は設定確認後に接続してください。 |
| LuCI | 追加ファイルをRAMで動かします。ASIC経路表、転送カウンター、RSTP、ポート状態、メモリーとストレージを確認できます。 |

銅線ポート1〜48を使用してください。SFPの49・50番は対象外です。ASICで転送される通信にはCPUのファイアウォール規則が適用されない場合があります。相互通信を許可するVLANだけを[ASICルーティングの対象](L3.ja.md)にしてください。NATやファイアウォールの高速化は対象外です。

## クレジットとライセンス

Yamar50がOpenAI Codexの支援を受けて開発した非公式版です。無保証で提供します。独自の文書とMIT表記のコードには[MITライセンス](MIT.txt)、Linuxドライバー修正と経路管理プログラムには[GPL-2.0](GPL-2.0.txt)を適用します。LuCIなどの第三者コードは個別のライセンスと権利表示に従います。

[ライセンス一覧](LICENSES.md) · [第三者の権利表示](THIRD-PARTY-NOTICES.txt) · [追加の権利表示](SUPPLEMENT.txt) · [対応ソース一式](https://github.com/Yamar50/GS750E-L3/releases/download/v1.0.0-rc1/openwrt-gs750e-1.0.0-rc1-source.tar.zst) · [ビルド手順](BUILD.md) · [チェックサム](https://github.com/Yamar50/GS750E-L3/releases/download/v1.0.0-rc1/SHA256SUMS)
