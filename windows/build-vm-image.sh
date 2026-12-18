#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
output_dir="${1:-$repo_root/dist/windows}"
work_dir="${TMPDIR:-/tmp}/trevvm-windows-vm"
base_image="$work_dir/ubuntu-cloud.qcow2"
expanded_image="$work_dir/ubuntu-expanded.qcow2"
staged_image="$output_dir/trevvm.qcow2.tmp"

mkdir -p "$output_dir" "$work_dir"
rm -f "$expanded_image" "$staged_image"

if ! command -v virt-customize >/dev/null 2>&1 ||
   ! command -v virt-resize >/dev/null 2>&1 ||
   ! command -v qemu-img >/dev/null 2>&1; then
    echo "Install libguestfs-tools and qemu-utils before building the VM image." >&2
    exit 1
fi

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

qemu-img create -f qcow2 "$expanded_image" 16G
virt-resize --expand /dev/sda1 "$base_image" "$expanded_image"

virt-customize --network -a "$expanded_image" \
    --run-command "apt-get update" \
    --run-command "DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends software-properties-common xfce4 xfce4-terminal dbus-x11 x11vnc xvfb novnc python3-websockify" \
    --upload "$repo_root/root/etc/apt/preferences.d/firefox-no-snap:/etc/apt/preferences.d/firefox-no-snap" \
    --upload "$repo_root/windows/vm/trevvm-xvfb.service:/etc/systemd/system/trevvm-xvfb.service" \
    --upload "$repo_root/windows/vm/trevvm-desktop.service:/etc/systemd/system/trevvm-desktop.service" \
    --upload "$repo_root/windows/vm/trevvm-vnc.service:/etc/systemd/system/trevvm-vnc.service" \
    --upload "$repo_root/windows/vm/trevvm-web.service:/etc/systemd/system/trevvm-web.service" \
    --run-command "add-apt-repository -y ppa:mozillateam/ppa" \
    --run-command "apt-get update" \
    --run-command "DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends firefox" \
    --run-command "useradd --create-home --shell /bin/bash trevvm" \
    --run-command "usermod --append --groups sudo trevvm" \
    --run-command "printf '%s\n' 'trevvm ALL=(ALL) NOPASSWD:ALL' > /etc/sudoers.d/trevvm" \
    --run-command "chmod 0440 /etc/sudoers.d/trevvm" \
    --run-command "mkdir -p /etc/systemd/system/multi-user.target.wants" \
    --run-command "ln -s ../trevvm-xvfb.service /etc/systemd/system/multi-user.target.wants/trevvm-xvfb.service" \
    --run-command "ln -s ../trevvm-desktop.service /etc/systemd/system/multi-user.target.wants/trevvm-desktop.service" \
    --run-command "ln -s ../trevvm-vnc.service /etc/systemd/system/multi-user.target.wants/trevvm-vnc.service" \
    --run-command "ln -s ../trevvm-web.service /etc/systemd/system/multi-user.target.wants/trevvm-web.service" \
    --run-command "apt-get clean && rm -rf /var/lib/apt/lists/* /var/tmp/* /tmp/*"

qemu-img check "$expanded_image"
qemu-img convert -c -O qcow2 "$expanded_image" "$staged_image"
qemu-img info "$staged_image"
mv -f "$staged_image" "$output_dir/trevvm.qcow2"

echo "Created $output_dir/trevvm.qcow2 (16 GiB maximum virtual disk; sparse allocation)."
