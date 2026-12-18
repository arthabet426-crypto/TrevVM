#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
output_dir="${1:-$repo_root/dist/windows}"
work_dir="${TMPDIR:-/tmp}/trevvm-windows-vm"
base_image="$work_dir/ubuntu-cloud.qcow2"
seed_disk="$work_dir/seed.img"
user_data="$work_dir/user-data"
meta_data="$work_dir/meta-data"
staged_image="$output_dir/trevvm.qcow2.tmp"
qmp_socket="$work_dir/qmp.sock"
serial_log="$work_dir/serial.log"
qemu_log="$work_dir/qemu.log"
vm_pid=

mkdir -p "$output_dir" "$work_dir"
rm -f "$seed_disk" "$staged_image" "$qmp_socket" "$serial_log" "$qemu_log"

for tool in cloud-localds mcopy qemu-img qemu-system-x86_64 curl sha256sum python3; do
    if ! command -v "$tool" >/dev/null 2>&1; then
        echo "Install cloud-image-utils and qemu-system-x86 before building the VM image." >&2
        exit 1
    fi
done

image_url="https://cloud-images.ubuntu.com/noble/current/noble-server-cloudimg-amd64.img"
checksums_url="https://cloud-images.ubuntu.com/noble/current/SHA256SUMS"

curl --fail --location --retry 3 "$image_url" --output "$base_image"
curl --fail --location --retry 3 "$checksums_url" --output "$work_dir/SHA256SUMS"

expected_hash="$(awk '$2 == "*noble-server-cloudimg-amd64.img" { print $1; exit }' "$work_dir/SHA256SUMS")"
if [[ -z "$expected_hash" ]]; then
    echo "Ubuntu's checksum manifest did not contain the expected image." >&2
    exit 1
fi
printf '%s  %s\n' "$expected_hash" "$base_image" | sha256sum --check --status

qemu-img resize "$base_image" 16G
{
    printf 'instance-id: iid-trevvm-portable\n'
    printf 'local-hostname: trevvm\n'
} > "$meta_data"

cat > "$user_data" <<EOF
#cloud-config
users:
  - default
  - name: trevvm
    gecos: TrevVM
    groups: [sudo]
    shell: /bin/bash
    lock_passwd: true
    sudo:
      - "ALL=(ALL) NOPASSWD:ALL"
write_files:
  - path: /etc/apt/preferences.d/firefox-no-snap
    owner: root:root
    permissions: '0644'
    content: |
      Package: firefox*
      Pin: release o=Ubuntu*
      Pin-Priority: -1
  - path: /etc/systemd/system/trevvm-xvfb.service
    owner: root:root
    permissions: '0644'
    encoding: b64
    content: $(base64 --wrap=0 "$repo_root/windows/vm/trevvm-xvfb.service")
  - path: /etc/systemd/system/trevvm-desktop.service
    owner: root:root
    permissions: '0644'
    encoding: b64
    content: $(base64 --wrap=0 "$repo_root/windows/vm/trevvm-desktop.service")
  - path: /etc/systemd/system/trevvm-vnc.service
    owner: root:root
    permissions: '0644'
    encoding: b64
    content: $(base64 --wrap=0 "$repo_root/windows/vm/trevvm-vnc.service")
  - path: /etc/systemd/system/trevvm-web.service
    owner: root:root
    permissions: '0644'
    encoding: b64
    content: $(base64 --wrap=0 "$repo_root/windows/vm/trevvm-web.service")
runcmd:
  - |
    set -e
    apt-get update
    DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends software-properties-common xfce4 xfce4-terminal dbus-x11 x11vnc xvfb novnc python3-websockify
    add-apt-repository -y ppa:mozillateam/ppa
    apt-get update
    DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends firefox
    systemctl enable --now trevvm-xvfb.service trevvm-desktop.service trevvm-vnc.service trevvm-web.service
    apt-get clean
    rm -rf /var/lib/apt/lists/* /var/tmp/* /tmp/*
EOF

cloud-localds --disk-format=raw --filesystem=vfat "$seed_disk" "$user_data" "$meta_data"

firmware_code=/usr/share/OVMF/OVMF_CODE_4M.fd
firmware_vars_template=/usr/share/OVMF/OVMF_VARS_4M.fd
if [[ ! -f "$firmware_code" || ! -f "$firmware_vars_template" ]]; then
    echo "OVMF firmware files were not installed." >&2
    exit 1
fi
cp "$firmware_vars_template" "$work_dir/OVMF_VARS.fd"

acceleration=tcg
if [[ -r /dev/kvm && -w /dev/kvm ]]; then
    acceleration=kvm
fi

qemu-system-x86_64 \
    -machine "q35,accel=$acceleration" \
    -m 4096 \
    -smp 2 \
    -drive if=pflash,format=raw,unit=0,file="$firmware_code",readonly=on \
    -drive if=pflash,format=raw,unit=1,file="$work_dir/OVMF_VARS.fd" \
    -drive file="$base_image",if=virtio,format=qcow2 \
    -drive file="$seed_disk",if=virtio,format=raw,readonly=on \
    -netdev user,id=net0,hostfwd=tcp:127.0.0.1:3000-:6080 \
    -device virtio-net-pci,netdev=net0 \
    -display none \
    -serial "file:$serial_log" \
    -qmp "unix:$qmp_socket,server=on,wait=off" \
    -no-reboot > "$qemu_log" 2>&1 &
vm_pid=$!

cleanup_vm() {
    if [[ -n "$vm_pid" ]] && kill -0 "$vm_pid" 2>/dev/null; then
        kill "$vm_pid" 2>/dev/null || true
        wait "$vm_pid" 2>/dev/null || true
    fi
}
trap cleanup_vm EXIT

ready=false
for attempt in $(seq 1 900); do
    if curl --fail --silent http://127.0.0.1:3000/vnc.html --output /dev/null; then
        ready=true
        break
    fi
    if ! kill -0 "$vm_pid" 2>/dev/null; then
        cat "$qemu_log" "$serial_log" 2>/dev/null || true
        echo "QEMU exited before the desktop became available." >&2
        exit 1
    fi
    sleep 2
done

if [[ "$ready" != true ]]; then
    cat "$qemu_log" "$serial_log" 2>/dev/null || true
    echo "Guest desktop did not become available within 30 minutes." >&2
    exit 1
fi
echo "Guest desktop is serving noVNC."

python3 - "$qmp_socket" <<'PY'
import json
import socket
import sys

client = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
client.connect(sys.argv[1])
stream = client.makefile("rwb")
json.loads(stream.readline())

for command in ("qmp_capabilities", "system_powerdown"):
    stream.write(json.dumps({"execute": command}).encode() + b"\r\n")
    stream.flush()
    while True:
        response = json.loads(stream.readline())
        if "error" in response:
            raise RuntimeError(response["error"])
        if "return" in response:
            break
client.close()
PY

for attempt in $(seq 1 60); do
    if ! kill -0 "$vm_pid" 2>/dev/null; then
        break
    fi
    sleep 1
done
if kill -0 "$vm_pid" 2>/dev/null; then
    echo "QEMU did not shut down cleanly after the smoke test." >&2
    exit 1
fi
wait "$vm_pid"
vm_pid=
trap - EXIT

qemu-img check "$base_image"
qemu-img convert -c -O qcow2 "$base_image" "$staged_image"
qemu-img info "$staged_image"
mv -f "$staged_image" "$output_dir/trevvm.qcow2"
mkdir -p "$output_dir/firmware"
cp "$firmware_code" "$output_dir/firmware/OVMF_CODE_4M.fd"
cp "$firmware_vars_template" "$output_dir/firmware/OVMF_VARS_4M.fd"
cp /usr/share/doc/ovmf/copyright "$output_dir/firmware/OVMF-COPYRIGHT.txt"

echo "Created $output_dir/trevvm.qcow2 (16 GiB maximum virtual disk; sparse allocation)."
