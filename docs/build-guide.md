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
```

If the Ansible server is in another subnet, add a route to it in VRF `MGMT`. Then save and reload, because `multi-agent` takes effect only after a reload. Finally, keep a restore point:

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

To deploy one block only, add its tag, for example `--tags services`.

**Check:** run `fabric.yml` again. It shows `changed=0` for each switch.

## 5. Test

The boot configuration of the hosts sets their addresses. On `HOST1`:

```bash
ping 192.168.10.20
```

## 6. Add a VLAN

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

## 7. Remove a VLAN

Deleting the line is not enough. Move the VLAN to `vlans_removed`, then run the same command:

```yaml
vlans_removed:
  - { id: 30, vni: 10030 }
```

## 8. Rebuild from scratch

On each switch, go back to the restore point:

```text
configure replace flash:base.cfg
```

Then run `ansible-playbook fabric.yml`. The Git repository is enough to rebuild the fabric.

To keep a copy of the running-configs, use `ansible-playbook backup.yml`. Git ignores the `configs/` folder, because these files contain password hashes.
