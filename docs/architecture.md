# Architecture

![Lab topology](images/topology.svg)

## 1. Fabric

- **Underlay:** eBGP on the `/30` links. It announces the loopbacks. The links use an MTU of 9214: VXLAN adds 50 bytes, so a full 1500-byte packet does not fit in a default link.
- **Overlay:** eBGP EVPN between the `Loopback0` addresses. The spine keeps the original next hop, so the tunnels go from leaf to leaf. These sessions do not follow the state of an interface, so BFD watches them: a lost peer is detected in about one second, instead of the 180-second BGP hold time.
- **MLAG:** `LEAF2` and `LEAF3` share one VTEP, `10.0.0.23`, on `Loopback1`. An iBGP session on VLAN 4093 is the backup path if one of them loses its uplink.
- **Services:** VLAN 10 is extended between the leaves (L2VNI 10010), with an anycast gateway in one VRF (L3VNI 50001).

## 2. Data and templates

| Where | What it holds |
|---|---|
| `host_vars/` | What belongs to one switch: AS of `SPINE1` and `LEAF1`, loopback, links |
| `group_vars/leafs_mlag.yml` | What the MLAG pair shares: AS, shared VTEP, peer link, port channels |
| `group_vars/leafs.yml` | What all the leaves share: VLANs, VNIs, VRF |
| `templates/` | The EOS commands, with variables instead of values |

For example, this line in `group_vars/leafs.yml`:

```yaml
vlans:
  - { id: 10, name: SERVEURS, vni: 10010, gateway: 192.168.10.1/24 }
```

produces these commands, among others, on `LEAF2`:

```text
vlan 10
   name SERVEURS
interface Vlan10
   vrf VRF-VLAN-SERVERS
   ip address virtual 192.168.10.1/24
interface Vxlan1
   vxlan vlan 10 vni 10010
router bgp 65012
   vlan 10
      rd 2:10010
      route-target both 10:10
      redistribute learned
```

## 3. What the playbook does

`fabric.yml` runs four blocks in order. Each one has a tag, so it can run alone.

| Tag | Switches | Content |
|---|---|---|
| `underlay` | All | Interfaces, loopbacks, eBGP |
| `mlag` | `LEAF2`, `LEAF3` | Peer link, VLANs 4093 and 4094, iBGP |
| `evpn` | All | EVPN sessions |
| `services` | All leaves | VLANs, VRF, VXLAN, RDs and RTs |

For each block, `tasks/push.yml` does two things:

1. It renders the template to a file in `generated/`, which shows the exact commands of each switch.
2. It pushes this file with `eos_config`, and saves the configuration of the switch only if something changed.

## 4. Limits

`eos_config` adds what is missing, but it does not remove what is no longer in the data. To delete a VLAN, declare it in `vlans_removed`. A tool like Arista AVD avoids this: it generates the full configuration and can replace the one on the switch.
