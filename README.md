# Arista VXLAN EVPN Fabric with Ansible

A complete VXLAN BGP EVPN fabric **deployed by one Ansible playbook**, on Arista vEOS-lab in Cisco Modeling Labs (CML).

The switches start with their management access only. YAML files hold the data, Jinja2 templates turn it into EOS commands, and Ansible pushes them through eAPI.

![Lab topology](docs/images/topology.svg)

## Features

- One playbook, four blocks: underlay, MLAG, EVPN and services
- Fabric data in YAML, separate from the templates
- Dry run with `--check --diff` before any change
- Idempotent: a second run changes nothing
- BFD on the EVPN sessions, and an underlay MTU sized for VXLAN
- VLANs added or removed on all the leaves from one file
- Switch password encrypted with Ansible Vault

## Documentation

| Page | Content |
|---|---|
| [Architecture](docs/architecture.md) | Fabric design, how data and templates produce the configuration |
| [IP plan](docs/ip-plan.md) | Addresses, AS numbers, VNIs, RDs and RTs |
| [Build guide](docs/build-guide.md) | From blank switches to a working fabric |
| [Validation](docs/validation.md) | Outputs from the running lab |

## Files

| Path | Role |
|---|---|
| [`inventory.yml`](inventory.yml) | Switches and groups |
| [`group_vars/`](group_vars/), [`host_vars/`](host_vars/) | Fabric data |
| [`templates/`](templates/) | One Jinja2 template per block |
| [`fabric.yml`](fabric.yml) | Main playbook |
| [`tasks/push.yml`](tasks/push.yml) | Renders a block, then pushes it |
| [`check_access.yml`](check_access.yml) | Tests the access to the switches |
| [`backup.yml`](backup.yml) | Saves the running-configs |
| [`configs/`](configs/) | Running-config of each switch after the deployment, and network setup of the hosts |

Built on CML 2.10 with EOS 4.33.1.1F, ansible-core 2.20.1 and arista.eos 12.0.0. The [CML topology](topology/ansible-evpn-lab.yaml) is included, the Arista image is not. This is a learning lab: single spine, no BGP authentication, and the eAPI certificates are not verified.
