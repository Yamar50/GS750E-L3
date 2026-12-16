# LuCI and routing · 管理画面とルーティング

## Start the optional Web UI · LuCIを起動

Set the switch's root password with `passwd` first. Download `gs750e-luci.tar.gz` and `SHA256SUMS` from the **same release** as the firmware. On your computer, compare the digest against the list. Then run these commands. Replace the default management address if you changed it.

先にSSHでスイッチへ入り、`passwd` でrootパスワードを設定してください。ファームウェアと**同じリリース**から `gs750e-luci.tar.gz` と `SHA256SUMS` を取得し、管理PCでハッシュを照合します。次に管理PCから以下を実行します。管理IPを変更した場合は読み替えてください。

```sh
scp -O gs750e-luci.tar.gz root@192.168.1.1:/tmp/
ssh root@192.168.1.1 '/sbin/gs750e-luci-external probe && /etc/init.d/gs750e-luci start'
ssh -N -L 127.0.0.1:18080:127.0.0.1:8080 root@192.168.1.1
```

Keep the last command running and open [LuCI over SSH](http://127.0.0.1:18080/cgi-bin/luci/). Login uses the switch's root account. Starting the UI briefly restarts `rpcd`. The bundle lives in RAM, so repeat the transfer and start after reboot. To diagnose startup, check `logread -e gs750e-luci` and `/tmp/gs750e-luci/ready`. Stop the UI with `/etc/init.d/gs750e-luci stop`.

最後のSSH接続を維持して[管理画面](http://127.0.0.1:18080/cgi-bin/luci/)を開きます。スイッチのrootアカウントでログインします。開始時には `rpcd` が一時的に再起動します。RAM展開なので再起動後は再転送と起動が必要です。起動状況は `logread -e gs750e-luci` と `/tmp/gs750e-luci/ready` で確認します。停止は `/etc/init.d/gs750e-luci stop` です。

### Optional persistent setup · 自動読み込み

To fetch at boot, serve only the matching bundle from your own server. Write its single-line URL to `/etc/gs750e-luci.url`, run `/etc/init.d/gs750e-luci enable` and remove any old RAM upload before testing the URL. The digest pinned in the firmware is checked **before extraction**. If the file is unavailable, the GUI will remain down. No server is configured by default.

For direct HTTPS access, supply a dedicated matching certificate and key in `/etc/gs750e-luci.crt` and `/etc/gs750e-luci.key` (private key mode 0600). Put the management IPv4 address and port, e.g. `192.168.1.1:443`, in `/etc/gs750e-luci.listen`. Restrict management access before restarting the service. Never share a private key between switches.

起動時に取得する場合は、自分の配信サーバーに対応するアーカイブだけを置き、URLを `/etc/gs750e-luci.url` に1行で記入して `/etc/init.d/gs750e-luci enable` を実行します。手動転送したファイルが優先されます。本体に記録したハッシュと一致した場合だけ展開します。取得に失敗するとGUIは起動しません。初期状態では配信先を設定していません。

HTTPSで直接管理する場合は機器専用の証明書と秘密鍵を上記パスに置き、秘密鍵の権限を0600にします。管理用IPv4アドレスとポートを `/etc/gs750e-luci.listen` に設定し、管理経路のアクセスを制限してからサービスを再起動します。

## Route between trusted VLANs · 信頼するVLAN間の転送

Create the VLAN interfaces and configure IP addresses, client gateways and forwarding first. Confirm ordinary routing before enabling acceleration. The manager uses **Linux device names**. It does not create VLANs or implement firewall isolation. Only use mutually trusted networks. A host route alone does not establish hardware forwarding.

先にVLAN、IP、端末のゲートウェイ、転送設定を準備し、通常のルーティングを確認します。LuCIの「ネットワーク → ASIC L3ルーティング」で相互通信を許可するVLANだけを選びます。以下は作成済みのLinuxデバイス `switch.10` と `switch.20` を使う例です。ホスト経路の存在だけではASIC転送の証明になりません。

```sh
uci -q delete gs750e_onlink.main.interface
uci add_list gs750e_onlink.main.interface='switch.10'
uci add_list gs750e_onlink.main.interface='switch.20'
uci set gs750e_onlink.main.max_hosts='128'
uci set gs750e_onlink.main.enabled='1'
uci commit gs750e_onlink
/etc/init.d/gs750e-onlinkd restart
ip -4 route show proto 201
ip -6 route show proto 201
cat /sys/kernel/debug/realtek_otto_l3/routes
```

Send traffic between endpoints and compare ASIC packet counters before and after. To disable automatic route registration, run the commands below. Check Linux forwarding and firewall rules separately.

端末間で通信し、ASIC経路表のパケット数が増えることを確認します。以下で自動登録を解除します。LinuxのIP転送とファイアウォールは別途確認してください。

```sh
uci set gs750e_onlink.main.enabled='0'
uci commit gs750e_onlink
/etc/init.d/gs750e-onlinkd stop
```
