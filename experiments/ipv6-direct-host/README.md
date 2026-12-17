# Direct IPv6 host routes on a NETGEAR GS750E

The [driver change](otto-ipv6-direct-host.patch) lets a direct IPv6 unicast `/128` use the destination as its next hop. The switch still needs an explicit host route. A direct `/64` does not identify a single neighbour.

The [gs750e-onlinkd implementation](gs750e-onlinkd/src/onlinkd.c) is a separate experiment. It follows Linux neighbour and route updates on selected VLAN devices, installs IPv4 `/32` and direct IPv6 `/128` routes for eligible neighbours, and removes stale entries. The driver comparison used manual IPv6 routes with this service stopped. The optional third condition used version 0.2.0-r3.

## Experiment

The base was [OpenWrt at 191815ac8](https://github.com/ehb/openwrt/commit/191815ac88649d8ae15fda2291bf3d47bf1d8d8e) with Linux 6.18.68 on RTL8393M rev D. Both builds used the [same configuration](openwrt.diffconfig). The driver patch also applies to [86367d6d4](https://github.com/openwrt/openwrt/commit/86367d6d4e30f99150904580e430b9d08bb55cc5), where the file has identical contents. Only the earlier pair was tested on hardware.

Use an isolated test device. Keep management on port 2. Remove ports 3 through 9 from all bridges and bonds before connecting 3–4, 5–6 and 7–8. Leave port 9 free. Disconnect the pairs before a firmware change or a reboot that can put the ports back into a common bridge.

1. On each cold boot use the [unmodified suite at 7f59e601f](https://github.com/ehb/openwrt-realtek-agent/tree/7f59e601f1ce7a51083d2ecb5300ee5d25acb8f5/tests) and [selection](selected.txt). Follow the suite's tool and firewall instructions. Leave `NOHW` unset and keep `gs750e-onlinkd` stopped. The invocation was `bash tests/run-all.sh -t "$(cat selected.txt)" -o /tmp/agent-bench/output -f lan9 lan3 lan4 lan5 lan6 lan7 lan8`. The second run also passed `-b /tmp/agent-bench/baseline` with a copy of the first output. The clocks in the reports were unsynchronized.
2. After the suite, repeat `l3-hw-contract.sh` with the service stopped and running. Run the separate [direct-host benchmark](direct.sh) on the same boot. It reuses the setup from [ehb's l3-hw-contract.sh](https://github.com/ehb/openwrt-realtek-agent/blob/7f59e601f1ce7a51083d2ecb5300ee5d25acb8f5/tests/l3-hw-contract.sh) under GPL-2.0-only. The original header describes the parent script. The benchmark body starts after the namespace setup. It requires debugfs, full iproute2 tools, nft, tcpdump, iputils ping, fractional sleep, Bash, and executable `./iperf3` and `./onlinkd` in a fresh working directory. Capture stdout and stderr from `bash direct.sh lan3 lan4 lan5 lan6`. Restore the original firewall and check that the temporary routes and namespaces are gone after testing.
3. The driver comparison adds `2001:db8:10::2/128 dev br_l3c.10` and `2001:db8:20::2/128 dev br_l3c.20` with protocol 201 and metric 42700. The automatic condition runs `./onlinkd --limit 128 br_l3c.10 br_l3c.20`. Reserve these identifiers for the experiment. Each boot interleaves three repetitions of each condition.

The benchmark ran the C program directly. To build just this program use a Linux target compiler and `$CC -std=c11 -O2 -Wall -Wextra -Werror -o onlinkd gs750e-onlinkd/src/onlinkd.c`. The [package recipe](gs750e-onlinkd/Makefile) and disabled service files are provided for reference. The [namespace regression test](gs750e-onlinkd/tests/onlinkd_ipv6_test.py) takes the path of a native Linux build. It requires root on a disposable Linux system. The automatic route manager is intended for trusted, destination-based routing.

## Observations

| IPv6 TCP receiver median (Mbit/s) | Before 20→10 | After 20→10 | Before 10→20 | After 10→20 |
|---|---:|---:|---:|---:|
| Connected prefixes only | 110.76 | 109.30 | 117.10 | 111.96 |
| Manual /128 | 109.06 | 192.87 | 115.88 | 192.56 |
| Automatic /128 | 109.28 | 191.50 | 115.47 | 191.89 |

The endpoints ran on the switch in separate namespaces. Each direction ran separately with one TCP stream, a 2 s warm-up and 10 s of measurement. Each firmware required a separate boot. The three conditions within each column share the same boot. These numbers include endpoint CPU cost.

| Evidence | Before | After |
|---|---|---|
| 25 scripts, 16 passed, 7 failed, 2 skipped on each | [report](results/before/table) | [report](results/after/table) |
| LAG forwarding | [log](results/before/lag-hw.txt) | [log](results/after/lag-hw.txt) |
| Original L3 contract | [log](results/before/l3-hw-contract.txt) | [log](results/after/l3-hw-contract.txt) |
| TCP runs | [CSV](results/before/tcp.csv) | [CSV](results/after/tcp.csv) |
| ICMP and counters | [CSV](results/before/ping.csv) | [CSV](results/after/ping.csv) |
| Contract tests with the service stopped and running | [CSV](results/before/contract.csv) | [CSV](results/after/contract.csv) |
| Another prefix via the same neighbour | [log](results/before/via.txt) | [log](results/after/via.txt) |

A blank ASIC counter field indicates no matching counter was sampled. In the manual IPv6 condition the two host counters on the modified driver each increased by 60 across the three ping runs. Both builds delivered 60 of 60 requests with a hop limit of 63. CPU-side VLAN TX counts for TCP dropped from 120,211–126,910 to 0–1 per run.

The source of `gs750e-onlinkd` used here has SHA-256 `a5c7c6c321c67be5d09dc6dbbe46765b408ce13dbefa9a58fdf364fe9b78e80f`. The test helper retains its upstream license. The service files are from [GS750E-L3](https://github.com/Yamar50/GS750E-L3/tree/dbe7c9a7a8177b79fcf402b5c373ccfaae8832ee). OpenAI Codex assisted with development, test automation, analysis and drafting.
