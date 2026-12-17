#!/usr/bin/env python3
"""IPv6 ND/FIB and mixed-family regression in a disposable Linux netns."""
import json
import os
from pathlib import Path
import subprocess
import sys
import time

exe = str(Path(sys.argv[1]).resolve())
ns = f"onlink-v6-{os.getpid()}"
process = None
A, B = 'fd75:750e:103::2', 'fd75:750e:104::2'
checks = []


def cmd(*args, check=True):
    return subprocess.run(args, text=True, capture_output=True, check=check)


def ip(*args):
    return cmd('ip', '-n', ns, *args)


def run(*args):
    r = cmd('ip', 'netns', 'exec', ns, exe, '--once', *args, 'svi103', 'svi104')
    assert not r.stderr, r.stderr
    return r.stdout


def routes(family='-6'):
    return json.loads(ip(family, '-j', 'route', 'show', 'proto', '201').stdout)


def hosts(family='-6'):
    return sorted(r['dst'].split('/')[0] for r in routes(family) if r.get('metric') == 42700)


def neigh(addr, dev='svi103', state='permanent'):
    ip('neigh', 'replace', addr, 'lladdr', '02:11:22:33:44:55', 'nud', state, 'dev', dev)


def expect(label, v6=(A, B), v4=('198.18.103.2', '198.18.104.2')):
    assert hosts() == sorted(v6), (label, routes())
    assert hosts('-4') == sorted(v4), (label, routes('-4'))
    checks.append(label)
    print('PASS', label, flush=True)


def wait_hosts(expected):
    deadline = time.monotonic() + 5
    while time.monotonic() < deadline:
        if hosts() == sorted(expected):
            return
        time.sleep(.1)
    raise AssertionError(('event timeout', routes()))


cmd('ip', 'netns', 'add', ns)
try:
    for dev, net in [('svi103', 103), ('svi104', 104), ('excluded', 105)]:
        ip('link', 'add', dev, 'type', 'dummy')
        ip('link', 'set', dev, 'up')
        ip('addr', 'add', f'198.18.{net}.1/24', 'dev', dev)
        ip('-6', 'addr', 'add', f'fd75:750e:{net}::1/64', 'dev', dev, 'nodad')
        neigh(f'198.18.{net}.2', dev)
        neigh(f'fd75:750e:{net}::2', dev)
    assert 'would_add' in run('--dry-run') and not routes() and not routes('-4')
    run()
    expect('IPv4+IPv6 resolved neighbors and interface allowlist')
    # The neighbor already exists when an operator selects it as a gateway.
    # A self-referential /128 makes ip6_route_check_nh reject this addition.
    remote = '2001:db8:113::/64'
    ip('-6', 'route', 'add', remote, 'via', A, 'dev', 'svi103')
    run()
    expect('IPv6 gateway added after neighbor learning')
    assert f'via {A}' in ip('-6', 'route', 'show', remote).stdout
    for r in routes():
        assert 'gateway' not in r and 'onlink' not in r['flags'], r
    run('--cleanup')
    assert f'via {A}' in ip('-6', 'route', 'show', remote).stdout
    run()
    expect('IPv6 gateway configured before neighbor learning')
    assert f'via {A}' in ip('-6', 'route', 'show', remote).stdout
    ip('-6', 'route', 'del', remote)
    run('--cleanup')
    ip('-6', 'route', 'add', A + '/128', 'via', A, 'dev', 'svi103',
       'onlink', 'proto', '201', 'metric', '42700')
    run()
    expect('Old IPv6 self-gateway entry replaced during upgrade')
    assert all('gateway' not in r for r in routes()), routes()
    assert not run().strip().splitlines()[:-1], 'unexpected churn'
    ip('-6', 'route', 'add', remote, 'via', A, 'dev', 'svi103')
    ip('-6', 'route', 'del', remote)
    run('--cleanup')
    ip('-6', 'route', 'add', A + '/128', 'dev', 'svi103', 'proto', 'static', 'metric', '42700')
    run()
    expect('Preserve non-owned direct IPv6 /128', (B,))
    run('--cleanup')
    assert A in ip('-6', 'route', 'show', 'proto', 'static').stdout
    ip('-6', 'route', 'del', A + '/128', 'dev', 'svi103', 'proto', 'static', 'metric', '42700')
    run()
    expect('IPv6 direct host route recovery')

    for state in ('failed', 'incomplete'):
        ip('-6', 'neigh', 'replace', A, 'nud', state, 'dev', 'svi103')
        run()
        expect(f'IPv6 {state} withdrawal preserves IPv4', (B,))
    for state in ('stale', 'delay', 'probe', 'reachable', 'permanent'):
        neigh(A, state=state)
        run()
        expect(f'IPv6 {state} resolved neighbor')

    ip('-6', 'route', 'add', 'blackhole', 'fd75:750e:103::/80')
    run(); expect('IPv6 administrator more-specific blackhole', (B,))
    ip('-6', 'route', 'del', 'blackhole', 'fd75:750e:103::/80')
    ip('-6', 'route', 'add', A + '/128', 'via', 'fd75:750e:104::3', 'dev', 'svi104')
    run(); expect('IPv6 administrator host route precedence', (B,))
    ip('-6', 'route', 'del', A + '/128', 'via', 'fd75:750e:104::3', 'dev', 'svi104')
    run(); expect('IPv6 route recovery after administrator removal')

    ip('-6', 'route', 'add', 'fd75:750e:103::/80', 'dev', 'svi103', 'proto', 'ra')
    run(); expect('RA-learned prefix not promoted to hardware host routes', (B,))
    ip('-6', 'route', 'del', 'fd75:750e:103::/80', 'dev', 'svi103', 'proto', 'ra')
    ip('-6', 'route', 'add', 'fd75:750e:103::/80', 'from', 'fd75:750e:104::/64', 'dev', 'svi103')
    run(); expect('Source-specific route is not overridden', (B,))
    ip('-6', 'route', 'del', 'fd75:750e:103::/80', 'from', 'fd75:750e:104::/64', 'dev', 'svi103')
    run()

    ip('-6', 'rule', 'add', 'priority', '100', 'lookup', '100')
    run(); expect('IPv6 policy rule withdraws only IPv6', ())
    ip('-6', 'rule', 'del', 'priority', '100')
    ip('-4', 'rule', 'add', 'priority', '100', 'lookup', '100')
    run(); expect('IPv4 policy rule withdraws only IPv4', v4=())
    ip('-4', 'rule', 'del', 'priority', '100')
    run(); expect('Both families restored after policy removal')

    neigh(A, 'svi104')
    run(); expect('IPv6 duplicate across interfaces rejected', (B,))
    ip('-6', 'neigh', 'del', A, 'dev', 'svi104')
    for bad in ['fd75:750e:103::1', 'fd75:750e:103::', 'fe80::1234',
                'fd75:750e:999::2', '::ffff:192.0.2.1']:
        neigh(bad)
    run(); expect('IPv6 local/anycast/link-local/off-subnet/mapped exclusions')
    run('--limit', '3')
    expect('Shared IPv4+IPv6 host capacity limit', (A,))
    run(); expect('Capacity restored')

    ip('-6', 'addr', 'del', 'fd75:750e:103::1/64', 'dev', 'svi103')
    run(); expect('IPv6 interface address removal', (B,))
    ip('-6', 'addr', 'add', 'fd75:750e:103::1/64', 'dev', 'svi103', 'nodad')
    run(); expect('IPv6 interface address restored')
    ip('link', 'set', 'svi103', 'down')
    run(); expect('Link-down withdraws both families', (B,), ('198.18.104.2',))
    ip('link', 'set', 'svi103', 'up')
    # Linux may remove IPv6 addresses on link-down, unlike IPv4.
    if 'fd75:750e:103::1' not in ip('-6', 'addr', 'show', 'dev', 'svi103').stdout:
        ip('-6', 'addr', 'add', 'fd75:750e:103::1/64', 'dev', 'svi103', 'nodad')
    time.sleep(1.2)
    neigh(A); neigh('198.18.103.2')
    run(); expect('Link-up restores both families')

    ip('-6', 'addr', 'add', '2001:db8:127::1/127', 'dev', 'svi103', 'nodad')
    neigh('2001:db8:127::')
    ip('-6', 'addr', 'add', '2001:db8:65:0:8000::1/65', 'dev', 'svi103', 'nodad')
    neigh('2001:db8:65:0:8000::2'); neigh('2001:db8:65:0:7fff::2')
    run(); expect('Global /127 and non-byte /65 prefix handling', (A, B, '2001:db8:127::', '2001:db8:65:0:8000::2'))
    for addr in ['2001:db8:127::1/127', '2001:db8:65:0:8000::1/65']:
        ip('-6', 'addr', 'del', addr, 'dev', 'svi103')
    run()

    ip('-6', 'route', 'add', 'fd75:750e:103::9/128', 'via', 'fd75:750e:103::9',
       'dev', 'svi103', 'onlink', 'proto', '201', 'metric', '42701')
    run('--cleanup')
    expect('Both-family cleanup', (), ())
    assert len(routes()) == 1 and routes()[0]['metric'] == 42701
    checks.append('Non-owned IPv6 route preserved')

    process = subprocess.Popen(['ip', 'netns', 'exec', ns, exe, 'svi103', 'svi104'],
                               stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
    wait_hosts((A, B))
    ip('-6', 'neigh', 'del', A, 'dev', 'svi103'); wait_hosts((B,))
    neigh(A); wait_hosts((A, B))
    ip('-6', 'rule', 'add', 'priority', '100', 'lookup', '100'); wait_hosts(())
    ip('-6', 'rule', 'del', 'priority', '100'); wait_hosts((A, B))
    process.terminate()
    out, err = process.communicate(timeout=8)
    assert process.returncode == 0 and not err, (out, err)
    process = None
    expect('ND and IPv6 rule event subscription, SIGTERM cleanup', (), ())
    assert len(routes()) == 1
    print(json.dumps({'passed': len(checks), 'checks': checks}))
finally:
    if process:
        process.terminate(); process.communicate(timeout=8)
    cmd('ip', 'netns', 'del', ns, check=False)
