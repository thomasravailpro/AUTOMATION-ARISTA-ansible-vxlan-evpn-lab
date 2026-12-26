# IP plan

## Switches

| Switch | AS | `Management1` (VRF `MGMT`) | `Loopback0` | `Loopback1` (shared VTEP) |
|---|---|---|---|---|
| `SPINE1` | 65001 | `192.168.1.200/24` | `10.0.0.1/32` | |
| `LEAF1` | 65011 | `192.168.1.201/24` | `10.0.0.10/32` (VTEP) | |
| `LEAF2` | 65012 | `192.168.1.202/24` | `10.0.0.20/32` | `10.0.0.23/32` |
| `LEAF3` | 65012 | `192.168.1.203/24` | `10.0.0.30/32` | `10.0.0.23/32` |

The management subnet is a home network. Change it in `inventory.yml` to match yours.

## Point-to-point links

| Subnet | Spine side | Leaf side |
|---|---|---|
| `172.16.0.0/30` | `SPINE1` Et1 `.1` | `LEAF1` Et1 `.2` |
| `172.16.0.4/30` | `SPINE1` Et2 `.5` | `LEAF2` Et1 `.6` |
| `172.16.0.8/30` | `SPINE1` Et3 `.9` | `LEAF3` Et1 `.10` |

## MLAG

| VLAN | Use | `LEAF2` | `LEAF3` |
|---|---|---|---|
| 4093 | iBGP | `10.255.254.1/30` | `10.255.254.2/30` |
| 4094 | MLAG control | `10.255.255.1/30` | `10.255.255.2/30` |

The peer link is Et2 on both switches, and the domain ID is `MLAG-23`.

## Services

| Element | Value |
|---|---|
| VRF | `VRF-VLAN-SERVERS`, L3VNI 50001, RT `50001:50001` |
| VLAN 10 | `192.168.10.0/24`, gateway `.1`, L2VNI 10010, RT `10:10` |
| Virtual MAC | `12:34:12:34:12:34` |
| VXLAN port | UDP 1024 (the standard port is 4789) |

The RD starts with the number of the leaf: `1:10010` on `LEAF1`, `2:10010` on `LEAF2`, `3:10010` on `LEAF3`.

## Hosts

| Host | Address | Port |
|---|---|---|
| `HOST1` | `192.168.10.10/24` | `LEAF1` Et5 |
| `HOST2` | `192.168.10.20/24` on `bond0` | `LEAF2` Et5 and `LEAF3` Et5, LACP |
