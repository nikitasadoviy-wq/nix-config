#!/usr/bin/env zsh
set -euo pipefail

vm_name="win10"
export LIBVIRT_DEFAULT_URI="qemu:///system"

if ! virsh dominfo "$vm_name" >/dev/null 2>&1; then
    print -u2 -- "Virtual machine '$vm_name' was not found in the system libvirt connection."
    exit 1
fi

vm_state="$(virsh domstate "$vm_name" | tr -d '\r')"

case "$vm_state" in
    running)
        ;;
    "shut off" | shutoff)
        virsh start "$vm_name"
        ;;
    paused)
        virsh resume "$vm_name"
        ;;
    *)
        print -u2 -- "Virtual machine '$vm_name' is in an unsupported state: $vm_state"
        exit 1
        ;;
esac

hyprctl dispatch workspace 6
exec virt-viewer -f -w -a "$vm_name"
