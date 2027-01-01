# Validation

Captured on the running lab, on EOS 4.33.1.1F, with ansible-core 2.20.1 and arista.eos 12.0.0. Outputs are shortened.

## 1. The playbook is idempotent

On a fabric already deployed, nothing changes:

```text
$ ansible-playbook fabric.yml
PLAY RECAP *********************************************************
LEAF1       : ok=6    changed=0    unreachable=0    failed=0
LEAF2       : ok=8    changed=0    unreachable=0    failed=0
LEAF3       : ok=8    changed=0    unreachable=0    failed=0
SPINE1      : ok=4    changed=0    unreachable=0    failed=0
```

## 2. The EVPN sessions are up

```text
LEAF1#show bgp evpn summary
  Neighbor V AS           MsgRcvd   MsgSent  InQ OutQ  Up/Down State   PfxRcd PfxAcc
  10.0.0.1 4 65001             19        17    0    0 00:08:18 Estab   6      6

LEAF2#show bgp evpn summary
  Neighbor V AS           MsgRcvd   MsgSent  InQ OutQ  Up/Down State   PfxRcd PfxAcc
  10.0.0.1 4 65001             19        16    0    0 00:08:12 Estab   4      4
```

## 3. The MLAG pair works as one VTEP

```text
LEAF2#show mlag
domain-id                          :             MLAG-23
peer-address                       :        10.255.255.2
peer-link                          :           Ethernet2
peer-config                        :          consistent
state                              :              Active
negotiation status                 :           Connected
Active-full                        :                   1
```

`LEAF1` sees only the shared address of `LEAF2` and `LEAF3`:

```text
LEAF1#show vxlan vtep
VTEP            Tunnel Type(s)
--------------- --------------
10.0.0.23       flood, unicast
```

## 4. The LACP bundle uses both links

The two interfaces of `HOST2` are in the same aggregator:

```text
HOST2:~$ grep -E 'Slave Interface|MII Status|Aggregator ID' /proc/net/bonding/bond0
MII Status: up
Slave Interface: eth0
MII Status: up
Aggregator ID: 1
Slave Interface: eth1
MII Status: up
Aggregator ID: 1
```

## 5. The hosts reach each other

| Test | Path | Result |
|---|---|---|
| `HOST1` pings `192.168.10.1` | Anycast gateway on `LEAF1` | 2 of 2 |
| `HOST1` pings `HOST2` | VLAN 10, L2VNI, from `LEAF1` to the MLAG pair | 5 of 5 |

## 6. BFD closes the EVPN session of an isolated leaf

Ethernet1 of `SPINE1` is shut down. `LEAF1` has no other uplink. The underlay session drops with the interface, then BFD closes the EVPN session:

```text
LEAF1#show bgp summary
Neighbor            AS Session State AFI/SAFI                AFI/SAFI State   NLRI Rcd   NLRI Acc
---------- ----------- ------------- ----------------------- -------------- ---------- ----------
10.0.0.1         65001 Established   L2VPN EVPN              Negotiated              6          6
172.16.0.1       65001 Idle          IPv4 Unicast            Configured              0          0

Jan  1 19:01:21 LEAF1 Bgp: %BGP-3-NOTIFICATION: sent to neighbor 10.0.0.1 (VRF default AS 65001) 6/10 (Cease/BFD down <Hard Reset>) 0 bytes

LEAF1#show bgp summary
10.0.0.1         65001 Active        L2VPN EVPN              Configured              0          0
172.16.0.1       65001 Idle          IPv4 Unicast            Configured              0          0
```

Without BFD, the EVPN session was still `Estab` 31 seconds after the same failure.
