# proxmox-iac

Ansible + Jinja2 abstraction over OpenTofu for managing Proxmox VMs and LXC containers.  
Define infrastructure in YAML (`host_vars`), generate `.tf` files, and apply with OpenTofu.

## Usage

```bash
# Generate TF files and run tofu plan
ansible-playbook generate.yml

# Apply after reviewing the plan
tofu apply
```

Add a new container: edit `host_vars/<node>/lxc.yml`, run the playbook, review the plan, apply.

---

## LXC Containers (`host_vars/<node>/lxc.yml`)

### Top-level container fields

| Variable | Type | Default | Required | Description |
|---|---|---|---|---|
| `name` | string | — | yes | Terraform resource name (no spaces) |
| `vm_id` | integer | — | yes | Proxmox container ID |
| `hostname` | string | — | yes | Hostname inside the container |
| `started` | bool | `true` | no | Whether the container should be running |
| `start_on_boot` | bool | `true` | no | Start automatically when the host boots |
| `unprivileged` | bool | `false` | no | Run as unprivileged (recommended: `true`) |
| `os_type` | string | `unmanaged` | no | OS type: `debian`, `ubuntu`, `centos`, `alpine`, etc. |
| `tags` | list(string) | `[]` | no | Proxmox tags for the container |

### `console`

| Variable | Type | Default | Required | Description |
|---|---|---|---|---|
| `console.tty_count` | integer | `2` | no | Number of TTYs |
| `console.type` | string | `tty` | no | Console type: `tty`, `console`, `shell` |

### `cpu` *(omit block to use 1 core with provider defaults)*

| Variable | Type | Default | Required | Description |
|---|---|---|---|---|
| `cpu.cores` | integer | `1` | no | Number of CPU cores |
| `cpu.architecture` | string | `amd64` | no | CPU architecture: `amd64`, `arm64` |
| `cpu.units` | integer | `1024` | no | CPU shares (cgroup weight). `1024` = normal priority |

### `disk`

| Variable | Type | Default | Required | Description |
|---|---|---|---|---|
| `disk.datastore_id` | string | `local` | no | Storage pool name |
| `disk.size` | integer | `4` | no | Root disk size in GB |
| `disk.replicate` | bool | `false` | no | Include in Proxmox replication jobs |

### `features`

| Variable | Type | Default | Required | Description |
|---|---|---|---|---|
| `features.nesting` | bool | `false` | no | Enable nested virtualisation (required for Docker) |
| `features.fuse` | bool | `false` | no | Enable FUSE mounts |
| `features.keyctl` | bool | `false` | no | Enable `keyctl()` syscall |
| `features.mknod` | bool | `false` | no | Allow `mknod()` for block devices |

### `memory`

| Variable | Type | Default | Required | Description |
|---|---|---|---|---|
| `memory.dedicated` | integer | `512` | no | RAM in MB |
| `memory.swap` | integer | `0` | no | Swap in MB |

### `network`

| Variable | Type | Default | Required | Description |
|---|---|---|---|---|
| `network.bridge` | string | `vmbr0` | no | Linux bridge to attach to |
| `network.name` | string | `eth0` | no | Interface name inside the container |
| `network.ip` | string | `dhcp` | no | IPv4 address in CIDR notation, or `dhcp` |
| `network.gateway` | string | — | no | Default gateway (required when `ip` is not `dhcp`) |
| `network.mac_address` | string | — | no | Fixed MAC address |
| `network.firewall` | bool | `false` | no | Enable Proxmox firewall on this interface |

### `mount_points` *(list)*

| Variable | Type | Default | Required | Description |
|---|---|---|---|---|
| `mount_points[].volume` | string | — | yes | Source path or storage volume |
| `mount_points[].path` | string | — | yes | Mount path inside the container |
| `mount_points[].read_only` | bool | `false` | no | Mount as read-only |
| `mount_points[].replicate` | bool | `false` | no | Include in replication jobs |

### `lifecycle`

| Variable | Type | Default | Required | Description |
|---|---|---|---|---|
| `lifecycle.ignore_changes` | list(string) | — | no | TF attributes to ignore after creation. Use `[mount_point]` for bind mounts — the Proxmox API only allows bind mounts for `root@pam`, not API tokens |

---

## Virtual Machines (`host_vars/<node>/vms.yml`)

### Top-level VM fields

| Variable | Type | Default | Required | Description |
|---|---|---|---|---|
| `name` | string | — | yes | Terraform resource name (no spaces) |
| `vm_id` | integer | — | yes | Proxmox VM ID |
| `vm_name` | string | `name` with `_` → `-` | no | Display name in Proxmox |
| `description` | string | — | no | Free-text description |
| `tags` | list(string) | `[]` | no | Proxmox tags |
| `on_boot` | bool | `true` | no | Start automatically when the host boots |
| `started` | bool | `true` | no | Whether the VM should be running |
| `machine` | string | `pc` | no | Machine type: `pc`, `q35` |
| `bios` | string | `seabios` | no | BIOS type: `seabios`, `ovmf` (UEFI) |
| `boot_order` | list(string) | — | no | Boot device order, e.g. `[scsi0, ide2]` |
| `scsi_hardware` | string | — | no | SCSI controller: `virtio-scsi-pci`, `virtio-scsi-single`, `lsi`, etc. |
| `os_type` | string | `other` | no | OS hint: `l26` (Linux), `win11`, `other`, etc. |

### `cpu`

| Variable | Type | Default | Required | Description |
|---|---|---|---|---|
| `cpu.type` | string | `qemu64` | no | Emulated CPU type. `host` passes through host CPU flags |
| `cpu.cores` | integer | `1` | no | Cores per socket |
| `cpu.sockets` | integer | `1` | no | Number of CPU sockets |

### `memory`

| Variable | Type | Default | Required | Description |
|---|---|---|---|---|
| `memory.dedicated` | integer | `512` | no | RAM in MB |
| `memory.floating` | integer | `0` | no | Balloon/floating memory in MB |

### `efi_disk` *(required for UEFI/OVMF)*

| Variable | Type | Default | Required | Description |
|---|---|---|---|---|
| `efi_disk.datastore_id` | string | — | yes | Storage pool |
| `efi_disk.file_format` | string | `raw` | no | Disk format |
| `efi_disk.type` | string | `2m` | no | EFI disk size: `2m` or `4m` |
| `efi_disk.pre_enrolled_keys` | bool | `false` | no | Enroll distro secure-boot keys |

### `disks` *(list)*

| Variable | Type | Default | Required | Description |
|---|---|---|---|---|
| `disks[].interface` | string | — | yes | Interface + index, e.g. `scsi0`, `sata1`, `virtio0` |
| `disks[].datastore_id` | string | `local-lvm` | no | Storage pool |
| `disks[].size` | integer | `8` | no | Disk size in GB |
| `disks[].file_format` | string | — | no | `raw`, `qcow2`, `vmdk` |
| `disks[].cache` | string | — | no | Cache mode: `none`, `writethrough`, `writeback`, `unsafe`, `directsync` |
| `disks[].discard` | string | — | no | TRIM/discard: `on` or `ignore` |

### `cdrom`

| Variable | Type | Default | Required | Description |
|---|---|---|---|---|
| `cdrom.interface` | string | `ide3` | no | IDE interface for the drive |
| `cdrom.file_id` | string | — | yes | ISO file ID, e.g. `local:iso/debian-12.iso` |

### `network_devices` *(list)*

| Variable | Type | Default | Required | Description |
|---|---|---|---|---|
| `network_devices[].model` | string | `virtio` | no | NIC model: `virtio`, `e1000`, `vmxnet3` |
| `network_devices[].bridge` | string | `vmbr0` | no | Linux bridge |
| `network_devices[].mac_address` | string | — | no | Fixed MAC address |
| `network_devices[].firewall` | bool | `false` | no | Enable Proxmox firewall |

### `agent`

| Variable | Type | Default | Required | Description |
|---|---|---|---|---|
| `agent.enabled` | bool | `false` | no | Enable QEMU guest agent |

### `serial_devices` *(list)*

| Variable | Type | Default | Required | Description |
|---|---|---|---|---|
| `serial_devices[].device` | string | `socket` | no | Serial device: `socket` or a host device path |

### `vga`

| Variable | Type | Default | Required | Description |
|---|---|---|---|---|
| `vga.type` | string | `std` | no | VGA type: `std`, `virtio`, `serial0`, `none` |

### `lifecycle`

| Variable | Type | Default | Required | Description |
|---|---|---|---|---|
| `lifecycle.ignore_changes` | list(string) | — | no | TF attributes to ignore drift on after creation |

---

## Examples

### Minimal LXC container (DHCP, 1 core, 512 MB)

```yaml
lxc_containers:
  - name: myapp
    vm_id: 120
    hostname: myapp
    disk:
      datastore_id: local-lvm
      size: 8
    network:
      ip: dhcp
```

### LXC with static IP, Docker support, and extra RAM

```yaml
lxc_containers:
  - name: docker_host
    vm_id: 115
    hostname: docker-host
    unprivileged: true
    os_type: debian
    memory:
      dedicated: 4096
      swap: 1024
    cpu:
      cores: 4
    disk:
      datastore_id: raid1pool
      size: 40
    network:
      mac_address: "BC:24:11:AA:BB:CC"
      ip: "192.168.0.20/24"
      gateway: "192.168.0.1"
      firewall: true
    features:
      nesting: true   # required for Docker
```

### LXC with a bind mount (e.g. media share for Plex)

```yaml
lxc_containers:
  - name: plex
    vm_id: 109
    hostname: plex
    started: true
    unprivileged: true
    os_type: debian
    memory:
      dedicated: 4096
      swap: 1024
    disk:
      datastore_id: raid1pool
      size: 20
    network:
      ip: dhcp
    features:
      nesting: true
    mount_points:
      - volume: /mnt/media
        path: /media
        read_only: true
        replicate: false
    lifecycle:
      ignore_changes:
        - mount_point  # bind mounts require root@pam, not API token
```

### UEFI VM with Talos Linux / cloud-init ISO

```yaml
vms:
  - name: talos_cp_01
    vm_name: talos-cp-01
    vm_id: 300
    description: "Talos Linux control plane"
    tags: [talos, k8s, controlplane]
    machine: q35
    bios: ovmf
    boot_order: [ide2, scsi0]
    scsi_hardware: virtio-scsi-pci
    os_type: l26
    cpu:
      type: host
      cores: 4
      sockets: 1
    memory:
      dedicated: 4096
    efi_disk:
      datastore_id: local-lvm
      type: 4m
    disks:
      - interface: scsi0
        datastore_id: local-lvm
        size: 50
        file_format: raw
        cache: writethrough
        discard: "on"
    cdrom:
      interface: ide2
      file_id: "local:iso/nocloud-amd64.iso"
    network_devices:
      - model: virtio
        bridge: vmbr0
    agent:
      enabled: true
    serial_devices:
      - device: socket
    vga:
      type: serial0
```

### Minimal Windows VM

```yaml
vms:
  - name: win11_desktop
    vm_id: 200
    vm_name: win11-desktop
    machine: q35
    bios: ovmf
    os_type: win11
    cpu:
      type: host
      cores: 4
    memory:
      dedicated: 8192
    efi_disk:
      datastore_id: local-lvm
      pre_enrolled_keys: true  # Windows requires enrolled secure-boot keys
    disks:
      - interface: scsi0
        datastore_id: local-lvm
        size: 80
        cache: writeback
    cdrom:
      interface: ide2
      file_id: "local:iso/Win11_23H2.iso"
    network_devices:
      - model: virtio
        bridge: vmbr0
    agent:
      enabled: true
```
