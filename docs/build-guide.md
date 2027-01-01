# Build guide

All values are in the [IP plan](ip-plan.md).

## 1. Import the topology

Replace each `CHANGE_ME` in [`topology/ansible-evpn-lab.yaml`](../topology/ansible-evpn-lab.yaml), then import it into CML. The external connector uses the `System Bridge` mode, which puts the management ports on your local network.

## 2. Prepare the switches

Each switch needs a management address, an account and eAPI. On `LEAF1`, on the console:

```text
hostname LEAF1
!
service routing protocols model multi-agent
!
username ansible privilege 15 role network-admin secret CHANGE_ME
!
vrf instance MGMT
!
interface Management1
   vrf MGMT
   ip address 192.168.1.201/24
!
management api http-commands
   no shutdown
   !
   vrf MGMT
      no shutdown
!
ip route vrf MGMT 0.0.0.0/0 192.168.1.1
```

The default route is the gateway of your local network. Then save and reload, because `multi-agent` takes effect only after a reload. Finally, keep a restore point:

```text
copy running-config flash:base.cfg
```

## 3. Prepare Ansible

On the Ansible server, in the folder of the repository:

```bash
ansible-galaxy collection install arista.eos

echo 'CHANGE_ME' > ~/.vault_pass && chmod 600 ~/.vault_pass

cp group_vars/all/vault.yml.example group_vars/all/vault.yml
nano group_vars/all/vault.yml
ansible-vault encrypt group_vars/all/vault.yml
```

`~/.vault_pass` holds the Vault passphrase, and `vault.yml` the password of the `ansible` account.

**Check:** `ansible-playbook check_access.yml` ends with `ok=2` for the four switches. The answers show `multi-agent`, and LLDP neighbors that match the cabling.

## 4. Deploy the fabric

See what will change, without touching the switches:

```bash
ansible-playbook fabric.yml --tags underlay --check --diff
```

Then deploy everything:

```bash
ansible-playbook fabric.yml
```

To deploy one block only, add its tag, for example `--tags services`. If a virtual switch is slow and a task times out, add `-e ansible_command_timeout=180`.

**Check:** run `fabric.yml` again. It shows `changed=0` for each switch. On `SPINE1`, `show bfd peers` lists the three leaves as `Up`. The expected result is in [`configs/`](../configs/).

## 5. Configure the hosts

The imported topology already contains these commands. They run at each boot, and the files are [`HOST1.sh`](../configs/HOST1.sh) and [`HOST2.sh`](../configs/HOST2.sh).

`HOST2` is connected to `LEAF2` and `LEAF3` with an LACP bond:

```bash
sudo modprobe bonding mode=802.3ad miimon=100 lacp_rate=1
sudo ip addr flush dev eth0
sudo ethtool -s eth0 speed 1000 duplex full
sudo ethtool -s eth1 speed 1000 duplex full
sudo ip link set eth0 down
sudo ip link set eth1 down
sudo ip link set bond0 up
sudo sh -c 'echo +eth0 > /sys/class/net/bond0/bonding/slaves'
sudo sh -c 'echo +eth1 > /sys/class/net/bond0/bonding/slaves'
sudo ip addr add 192.168.10.20/24 dev bond0
sudo ip route add default via 192.168.10.1
```

- `mode=802.3ad` selects LACP, and `lacp_rate=1` asks the switches for a message every second.
- LACP needs a speed and a full duplex mode, which the virtual ports do not report. `ethtool` sets them.
- A port must be down before it joins the bond.

On the switch side, the `services` block creates the matching port channel on `LEAF2` and `LEAF3`:

```text
interface Port-Channel10
   switchport access vlan 10
   mlag 10
interface Ethernet5
   channel-group 10 mode active
```

**Check:** on `HOST2`, `cat /proc/net/bonding/bond0` shows the same aggregator ID for `eth0` and `eth1`. On `LEAF2`, `show mlag interfaces` shows `active-full`.

## 6. Test

Test from `HOST1`:

```bash
ping 192.168.10.20
ping -s 1472 192.168.10.20
```

The second ping sends full 1500-byte packets, which become 1550 bytes in VXLAN. If only the first one works, check the MTU of the links between the switches.

## 7. Add a VLAN

Add one line under `vlans` in `group_vars/leafs.yml`:

```yaml
vlans:
  - { id: 10, name: SERVEURS, vni: 10010, gateway: 192.168.10.1/24 }
  - { id: 30, name: AUTOMATED, vni: 10030, gateway: 192.168.30.1/24 }
```

```bash
ansible-playbook fabric.yml --tags services
```

**Check:** on `LEAF1`, `show bgp evpn route-type imet` shows the RDs `1:10030`, `2:10030` and `3:10030`.

## 8. Remove a VLAN

Deleting the line is not enough. Move the VLAN to `vlans_removed`, then run the same command:

```yaml
vlans_removed:
  - { id: 30, vni: 10030 }
```

## 9. Rebuild from scratch

On each switch, go back to the restore point:

```text
configure replace flash:base.cfg
```

Then run `ansible-playbook fabric.yml`. The Git repository is enough to rebuild the fabric.

To keep a copy of the running-configs, use `ansible-playbook backup.yml`. Git ignores the `backups/` folder, because these files contain password hashes.
