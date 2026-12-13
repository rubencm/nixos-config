#!/usr/bin/env bash
set -euo pipefail

# Creates a VirtualBox VM and installs NixOS along with this flake completely unattended.
#
# Usage:
#   ./scripts/create-vbox-vm.sh [options] [host]
#
# Options:
#   -H, --host <host>     Host from nixosConfigurations in modules/hosts/ (default: vbox)
#   -n, --name <name>     VirtualBox VM name (default: NixOS-Test)
#   -y, --yes             Delete any existing VM with the same name without prompting
#   --iso <path>          Path to a NixOS ISO (if omitted, searches ~/Downloads or downloads it)
#   --download-iso        Download the official minimal NixOS 26.11 ISO if --iso was not set
#   --ram <MB>            RAM in MB (default: 8192)
#   --cpus <N>            Number of CPUs (default: 4)
#   --disk <MB>           Disk size in MB (default: 65536)
#   --no-install          Only create the VM without running the unattended NixOS installation
#   --start               Start the VM in GUI mode after installation finishes
#   -h, --help            Show this help message

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
FLAKE_HOST="vbox"
VM_NAME="NixOS-Test"
VM_RAM_MB=8192
VM_CPUS=4
VM_DISK_MB=65536
ISO_PATH=""
DOWNLOAD_ISO=false
AUTO_INSTALL=true
START_AFTER_INSTALL=false
ASSUME_YES=false
ISO_URL="https://channels.nixos.org/nixos-26.11/latest-nixos-minimal-x86_64-linux.iso"
POSITIONAL_HOST_SET=false

usage() {
  sed -n '3,20s/^# \{0,1\}//p' "${BASH_SOURCE[0]}"
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    -H|--host)
      [[ $# -lt 2 ]] && { echo "Error: '$1' requires a host name."; exit 1; }
      FLAKE_HOST="$2"
      shift 2
      ;;
    --host=*)
      FLAKE_HOST="${1#*=}"
      shift
      ;;
    -n|--name)
      [[ $# -lt 2 ]] && { echo "Error: '$1' requires a VM name."; exit 1; }
      VM_NAME="$2"
      shift 2
      ;;
    -y|--yes)
      ASSUME_YES=true
      shift
      ;;
    --iso)
      [[ $# -lt 2 ]] && { echo "Error: '--iso' requires a path."; exit 1; }
      ISO_PATH="$2"
      shift 2
      ;;
    --download-iso)
      DOWNLOAD_ISO=true
      shift
      ;;
    --ram)
      [[ $# -lt 2 || ! "$2" =~ ^[0-9]+$ ]] && { echo "Error: '--ram' requires a numeric value in MB."; exit 1; }
      VM_RAM_MB="$2"
      shift 2
      ;;
    --cpus)
      [[ $# -lt 2 || ! "$2" =~ ^[0-9]+$ ]] && { echo "Error: '--cpus' requires an integer number of CPUs."; exit 1; }
      VM_CPUS="$2"
      shift 2
      ;;
    --disk)
      [[ $# -lt 2 || ! "$2" =~ ^[0-9]+$ ]] && { echo "Error: '--disk' requires a numeric value in MB."; exit 1; }
      VM_DISK_MB="$2"
      shift 2
      ;;
    --no-install)
      AUTO_INSTALL=false
      shift
      ;;
    --start)
      START_AFTER_INSTALL=true
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    -*)
      echo "Unknown option: $1"
      usage
      exit 1
      ;;
    *)
      if [[ "$POSITIONAL_HOST_SET" == false ]]; then
        FLAKE_HOST="$1"
        POSITIONAL_HOST_SET=true
        shift
      else
        echo "Unexpected argument: $1"
        usage
        exit 1
      fi
      ;;
  esac
done

for cmd in VBoxManage python3 bsdtar curl; do
  if ! command -v "$cmd" >/dev/null 2>&1; then
    echo "Error: required command '$cmd' was not found on the host system."
    exit 1
  fi
done

if ! grep -REq --include='*.nix' "nixosConfigurations\.(\"${FLAKE_HOST}\"|${FLAKE_HOST})[[:space:]]*=|(^|[[:space:].])(\"${FLAKE_HOST}\"|${FLAKE_HOST})[[:space:]]*=" "$REPO_DIR/flake.nix" "$REPO_DIR/modules/hosts" 2>/dev/null; then
  echo "Error: host '$FLAKE_HOST' does not appear to be defined in nixosConfigurations ($REPO_DIR/modules/hosts/)."
  exit 1
fi

VBOX_BASE="$(VBoxManage list systemproperties | sed -n 's/^Default machine folder:[[:space:]]*//p')"
VM_DIR="${VBOX_BASE}/${VM_NAME}"
DISK_PATH="${VM_DIR}/${VM_NAME}.vdi"

if VBoxManage showvminfo "$VM_NAME" >/dev/null 2>&1 || [[ -d "$VM_DIR" ]]; then
  echo "Virtual machine '$VM_NAME' already exists in VirtualBox."
  if [[ "$ASSUME_YES" == false ]]; then
    if [[ ! -t 0 ]]; then
      echo "Non-interactive run: pass --yes to delete it automatically or --name to choose another name."
      exit 1
    fi
    read -r -p "Do you want to delete it (including its disk) and continue with the installation? [y/N]: " CONFIRM_DELETE
    case "$CONFIRM_DELETE" in
      [yY]|[yY][eE][sS])
        ;;
      *)
        echo "Installation cancelled."
        exit 1
        ;;
    esac
  fi

  if VBoxManage showvminfo "$VM_NAME" >/dev/null 2>&1; then
    VM_STATE="$(VBoxManage showvminfo "$VM_NAME" --machinereadable 2>/dev/null | sed -n 's/^VMState="\(.*\)"/\1/p')"
    case "$VM_STATE" in
      running|paused|stuck|gurumeditation)
        echo "==> Powering off existing VM '$VM_NAME' (state: $VM_STATE)..."
        VBoxManage controlvm "$VM_NAME" poweroff >/dev/null 2>&1 || true
        for _ in $(seq 1 20); do
          cur_state="$(VBoxManage showvminfo "$VM_NAME" --machinereadable 2>/dev/null | sed -n 's/^VMState="\(.*\)"/\1/p')"
          [[ "$cur_state" == "poweroff" || "$cur_state" == "aborted" ]] && break
          sleep 1
        done
        ;;
      saved)
        VBoxManage discardstate "$VM_NAME" >/dev/null 2>&1 || true
        ;;
    esac
    echo "==> Deleting existing VM '$VM_NAME'..."
    VBoxManage unregistervm "$VM_NAME" --delete
  fi

  rm -rf "$VM_DIR"
fi

# Locate or download a NixOS ISO when needed
if [[ -z "$ISO_PATH" && ( "$AUTO_INSTALL" == true || "$DOWNLOAD_ISO" == true ) ]]; then
  if [[ "$DOWNLOAD_ISO" == false ]]; then
    for candidate in \
      "$HOME"/Downloads/nixos-*-26.11*-x86_64-linux.iso \
      "$HOME"/Downloads/nixos-*-26.05*-x86_64-linux.iso \
      "$HOME"/Downloads/nixos-*-x86_64-linux.iso; do
      if [[ -f "$candidate" ]]; then
        ISO_PATH="$candidate"
        echo "==> Using local ISO found at: $ISO_PATH"
        break
      fi
    done
  fi

  if [[ -z "$ISO_PATH" ]]; then
    mkdir -p "$HOME/Downloads"
    ISO_PATH="$HOME/Downloads/nixos-minimal-26.11-x86_64-linux.iso"
    if [[ ! -f "$ISO_PATH" ]]; then
      echo "==> Downloading official NixOS ISO to $ISO_PATH ..."
      curl -fL --progress-bar "$ISO_URL" -o "${ISO_PATH}.part"
      mv "${ISO_PATH}.part" "$ISO_PATH"
    else
      echo "==> Using already downloaded ISO at $ISO_PATH"
    fi
  fi
fi

if [[ -n "$ISO_PATH" && ! -f "$ISO_PATH" ]]; then
  echo "Error: ISO file '$ISO_PATH' does not exist"
  exit 1
fi

WORK_DIR="$(mktemp -d /tmp/vbox-nixos-install-XXXXXX)"
SERIAL_SOCK="${WORK_DIR}/serial.sock"
INSTALL_ACTIVE=false

cleanup() {
  local ec=$?
  if [[ "$INSTALL_ACTIVE" == true ]]; then
    echo "==> Cleaning up temporary installation resources..."
    VBoxManage controlvm "$VM_NAME" poweroff >/dev/null 2>&1 || true
    sleep 2
    VBoxManage modifyvm "$VM_NAME" --uart1 off >/dev/null 2>&1 || true
  fi
  rm -rf "$WORK_DIR"
  exit "$ec"
}
trap cleanup EXIT INT TERM

echo "==> Creating virtual machine '$VM_NAME' (UEFI, ${VM_RAM_MB} MB RAM, ${VM_CPUS} CPUs, $((VM_DISK_MB / 1024)) GB disk, flake host: #${FLAKE_HOST})..."
VBoxManage createvm --name "$VM_NAME" --ostype "Linux_64" --register

# 3D acceleration disabled due to VMSVGA 3D cursor incompatibility on GNOME Wayland (Mutter);
# xHCI + usbtablet enabled for seamless absolute pointer integration.
VBoxManage modifyvm "$VM_NAME" \
  --memory="$VM_RAM_MB" \
  --cpus="$VM_CPUS" \
  --firmware=efi \
  --boot1=disk \
  --boot2=dvd \
  --boot3=none \
  --boot4=none \
  --rtc-use-utc=on \
  --graphicscontroller=vmsvga \
  --vram=128 \
  --accelerate-3d=off \
  --usb-xhci=on \
  --mouse=usbtablet \
  --nic1=nat \
  --nic-type1=virtio \
  --nat-pf1="ssh,tcp,127.0.0.1,2223,,22" \
  --audio-driver=default \
  --audio-controller=hda \
  --audio-enabled=on \
  --clipboard-mode=bidirectional \
  --drag-and-drop=bidirectional

VBoxManage createmedium disk --filename "$DISK_PATH" --size "$VM_DISK_MB" --format VDI
VBoxManage storagectl "$VM_NAME" --name "SATA" --add sata --controller IntelAhci --portcount 2 --bootable on
VBoxManage storageattach "$VM_NAME" --storagectl "SATA" --port 0 --device 0 --type hdd --medium "$DISK_PATH" --nonrotational on --discard on

if [[ -n "$ISO_PATH" ]]; then
  VBoxManage storageattach "$VM_NAME" --storagectl "SATA" --port 1 --device 0 --type dvddrive --medium "$ISO_PATH"
else
  VBoxManage storageattach "$VM_NAME" --storagectl "SATA" --port 1 --device 0 --type dvddrive --medium emptydrive
fi

echo "==> Sharing this repository ($REPO_DIR) at /media/nixos-config inside the VM..."
VBoxManage sharedfolder add "$VM_NAME" \
  --name "nixos-config" \
  --hostpath "$REPO_DIR" \
  --automount \
  --auto-mount-point "/media/nixos-config"

VBoxManage sharedfolder modify "$VM_NAME" \
  --name "nixos-config" \
  --readonly=false \
  --automount=true \
  --auto-mount-point="/media/nixos-config" \
  --symlink-policy=any

if [[ "$AUTO_INSTALL" == false ]]; then
  echo "VM '$VM_NAME' created successfully (without unattended installation)."
  exit 0
fi

VBoxManage modifyvm "$VM_NAME" --uart1 0x3f8 4 --uart-mode1 server "$SERIAL_SOCK"

GUEST_SCRIPT="${WORK_DIR}/guest-install.sh"
cat > "$GUEST_SCRIPT" <<EOF
#!/usr/bin/env bash
set -euo pipefail

FLAKE_HOST="${FLAKE_HOST}"

on_err() {
  local ec=\$?
  printf '\n__NIXOS_INSTALL_%s__:%d\n' 'FAILED' "\$ec"
  sleep 2
  systemctl poweroff --force --force || poweroff -f
}
trap on_err ERR

echo "==> [VM] Waiting for network connectivity (DHCP)..."
for _ in \$(seq 1 30); do
  if ip route show default | grep -q default && getent hosts cache.nixos.org >/dev/null 2>&1; then
    break
  fi
  sleep 1
done

echo "==> [VM] Mounting shared folder /media/nixos-config..."
if ! mountpoint -q /media/nixos-config; then
  mkdir -p /media/nixos-config
  modprobe vboxsf || true
  mount -t vboxsf nixos-config /media/nixos-config
fi

echo "==> [VM] Preparing clean flake copy in /tmp/nixos-config..."
rm -rf /tmp/nixos-config
mkdir -p /tmp/nixos-config
tar -C /media/nixos-config --exclude='.git' --exclude='result*' -cf - . | tar -C /tmp/nixos-config -xf -

export NIX_CONFIG=$'experimental-features = nix-command flakes\nauto-optimise-store = true'

echo "==> [VM] Verifying/updating flake.lock in /tmp/nixos-config..."
nix flake lock path:/tmp/nixos-config
if [[ -f /tmp/nixos-config/flake.lock ]]; then
  cp /tmp/nixos-config/flake.lock /media/nixos-config/flake.lock 2>/dev/null || true
fi

# Initial LUKS passphrase for hosts with `storage.luks.enable = true` when tested in VirtualBox
printf '%s' "nixos" > /tmp/secret.key
chmod 600 /tmp/secret.key

echo "==> [VM] Partitioning, formatting, and mounting disks with disko (#\$FLAKE_HOST)..."
nix run "path:/tmp/nixos-config#nixosConfigurations.\$FLAKE_HOST.config.system.build.destroyFormatMount" -- --yes-wipe-all-disks
rm -f /tmp/secret.key

echo "==> [VM] Installing NixOS with flake #\$FLAKE_HOST (this may take a few minutes)..."
nix shell nixpkgs#git -c nixos-install --no-root-passwd --no-channel-copy --flake "path:/tmp/nixos-config#\$FLAKE_HOST"

echo "==> [VM] Deduplicating /mnt/nix/store and trimming free blocks (fstrim)..."
nix store optimise --store /mnt || true
fstrim -v /mnt || true
mountpoint -q /mnt/boot && fstrim -v /mnt/boot || true
sync
umount -R /mnt || true
cryptsetup close luksdev 2>/dev/null || true
sync
printf '\n__NIXOS_INSTALL_%s__\n' 'SUCCESS'
sleep 2
systemctl poweroff || poweroff -f
EOF

echo "==> Starting '$VM_NAME' in headless mode to install NixOS (#${FLAKE_HOST})..."
INSTALL_ACTIVE=true
VBoxManage startvm "$VM_NAME" --type headless

python3 - "$ISO_PATH" "$SERIAL_SOCK" "$GUEST_SCRIPT" <<'PYEOF'
import base64
import codecs
import os
import re
import select
import socket
import subprocess
import sys
import time


ANSI_RE = re.compile(
    r"\x1b(?:\[[0-?]*[ -/]*[@-~]|\][^\x07\x1b]*(?:\x07|\x1b\\)|[PX^_][^\x1b]*\x1b\\|[ -/]*[0-~])"
    r"|\x9b[0-?]*[ -/]*[@-~]|\x9d[^\x07\x9c]*(?:\x07|\x9c)|[\x90\x98\x9e\x9f][^\x9c]*\x9c"
)
INCOMPLETE_RE = re.compile(
    r"(?:\x1b(?:\[[0-?]*[ -/]*|\][^\x07\x1b]{0,256}|[PX^_][^\x1b]{0,256}|[ -/]*)?"
    r"|\x9b[0-?]*[ -/]*|\x9d[^\x07\x9c]{0,256}|[\x90\x98\x9e\x9f][^\x9c]{0,256}|\r)$"
)
CTRL_RE = re.compile(r"[\x00-\x08\x0b\x0c\x0e-\x1f\x7f-\x9f]")


def clean_stream(chunk_text, carry, is_tty, final=False):
    """Strip ANSI/VT sequences (including OVMF/GRUB queries) across chunk boundaries."""
    data = carry + chunk_text
    carry = ""
    if not final:
        m = INCOMPLETE_RE.search(data)
        if m:
            data, carry = data[: m.start()], m.group(0)
    cleaned = CTRL_RE.sub("", ANSI_RE.sub("", data)).replace("\r\n", "\n")
    plain = cleaned.replace("\r", "\n")
    display = cleaned.replace("\r", "\r\x1b[2K" if is_tty else "\n")
    return display, plain, carry


iso_path, sock_path, guest_script_path = sys.argv[1], sys.argv[2], sys.argv[3]

cfg_text = subprocess.check_output(["bsdtar", "-xOf", iso_path, "EFI/BOOT/grub.cfg"]).decode(
    "utf-8", errors="replace"
)
m_linux = re.search(r"^\s*linux\s+(/boot/\S+)\s+(.*)$", cfg_text, flags=re.MULTILINE)
m_initrd = re.search(r"^\s*initrd\s+(/boot/\S+)", cfg_text, flags=re.MULTILINE)
if not m_linux or not m_initrd:
    raise RuntimeError("Could not find linux/initrd entries in EFI/BOOT/grub.cfg inside the ISO")

kernel_path = m_linux.group(1)
kernel_args = re.sub(
    r"\bconsole=\S+",
    "",
    m_linux.group(2).replace("${isoboot}", "").replace("splash", ""),
).strip()
initrd_path = m_initrd.group(1)

with open(guest_script_path, "rb") as f:
    b64_payload = base64.b64encode(f.read()).decode("ascii")

deadline = time.time() + 30
while not os.path.exists(sock_path):
    if time.time() > deadline:
        raise RuntimeError(f"Serial socket {sock_path} did not appear")
    time.sleep(0.2)

s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
for _ in range(50):
    try:
        s.connect(sock_path)
        break
    except OSError:
        time.sleep(0.2)
else:
    raise RuntimeError(f"Could not connect to serial socket {sock_path}")

s.setblocking(False)

decoder = codecs.getincrementaldecoder("utf-8")("replace")
is_tty = sys.stdout.isatty() and os.environ.get("TERM", "dumb") != "dumb"
carry = ""
last_char = "\n"

buf = ""
grub_t_sent = False
grub_cmd_sent = False
shell_ready = False
payload_sent = False
install_status = None
last_probe = 0.0
kernel_booting_at = None
start_time = time.time()
overall_timeout = 3600  # 1 hour max for downloads/installation

while True:
    if time.time() - start_time > overall_timeout:
        raise RuntimeError("Installation timed out (60 min)")

    r, _, _ = select.select([s], [], [], 0.5)
    if r:
        try:
            chunk = s.recv(4096)
        except BlockingIOError:
            continue
        if not chunk:
            tail = decoder.decode(b"", final=True)
            display, plain, carry = clean_stream(tail, carry, is_tty, final=True)
            if display:
                sys.stdout.write(display)
                sys.stdout.flush()
                last_char = display[-1]
            if plain:
                buf = (buf + plain)[-16384:]
                if "__NIXOS_INSTALL_SUCCESS__" in buf:
                    install_status = "SUCCESS"
                elif "__NIXOS_INSTALL_FAILED__" in buf:
                    install_status = "FAILED"
            break

        text = decoder.decode(chunk, final=False)
        display, plain, carry = clean_stream(text, carry, is_tty, final=False)
        if display:
            sys.stdout.write(display)
            sys.stdout.flush()
            last_char = display[-1]

        buf = (buf + plain)[-16384:]

        if not grub_t_sent and "Press 't'" in buf:
            grub_t_sent = True
            time.sleep(1.5)
            s.sendall(b"tc")

        if not grub_cmd_sent and "grub>" in buf:
            grub_cmd_sent = True
            grub_cmds = (
                "search --set=root --file /EFI/nixos-installer-image\r"
                f"linux {kernel_path} {kernel_args} plymouth.enable=0 systemd.unit=multi-user.target console=tty0 console=ttyS0,115200n8\r"
                f"initrd {initrd_path}\r"
                "boot\r"
            )
            s.sendall(grub_cmds.encode("ascii"))
            kernel_booting_at = time.time()

        if not shell_ready and "__SHELL_READY__" in buf:
            shell_ready = True

        if "__NIXOS_INSTALL_SUCCESS__" in buf:
            install_status = "SUCCESS"
        elif "__NIXOS_INSTALL_FAILED__" in buf:
            install_status = "FAILED"

    now = time.time()
    if (
        grub_cmd_sent
        and not shell_ready
        and kernel_booting_at is not None
        and (now - kernel_booting_at) > 6.0
        and (now - last_probe) > 3.0
    ):
        last_probe = now
        try:
            if "login:" in buf.lower() and "nixos@" not in buf and "root@" not in buf:
                s.sendall(b"nixos\n")
                time.sleep(0.3)
            s.sendall(b"\nprintf '__SHELL_%s__\\n' 'READY'\n")
        except OSError:
            pass

    if shell_ready and not payload_sent:
        payload_sent = True
        cmd = (
            "stty -echo 2>/dev/null || true\n"
            f"printf '%s' '{b64_payload}' | base64 -d > /tmp/guest-install.sh\n"
            "chmod +x /tmp/guest-install.sh\n"
            "stty echo 2>/dev/null || true\n"
            "sudo bash /tmp/guest-install.sh\n"
        )
        s.sendall(cmd.encode("ascii"))

s.close()

if last_char != "\n":
    sys.stdout.write("\n")
    sys.stdout.flush()

if install_status != "SUCCESS":
    sys.stderr.write("\nError: unattended NixOS installation did not complete successfully.\n")
    sys.exit(1)
PYEOF

echo "==> Waiting for the VM to finish shutting down..."
for _ in $(seq 1 60); do
  if VBoxManage showvminfo "$VM_NAME" --machinereadable 2>/dev/null | grep -q '^VMState="poweroff"'; then
    break
  fi
  sleep 1
done

# Eject the ISO, switch to Legacy BIOS if requested by the host (e.g. `vps`), and disable the temporary serial port
VBoxManage storageattach "$VM_NAME" --storagectl "SATA" --port 1 --device 0 --type dvddrive --medium emptydrive
if grep -REq --include='*.nix' 'firmware[[:space:]]*=[[:space:]]*"bios"' "$REPO_DIR/modules/hosts/${FLAKE_HOST}" "$REPO_DIR/modules/hosts/${FLAKE_HOST}.nix" 2>/dev/null; then
  VBoxManage modifyvm "$VM_NAME" --firmware=bios
fi
VBoxManage modifyvm "$VM_NAME" --uart1 off
INSTALL_ACTIVE=false

echo ""
echo "=================================================================="
echo " NixOS (#${FLAKE_HOST}) installed successfully on '${VM_NAME}'"
echo "=================================================================="
echo " - User:             rubencm"
echo " - Initial password: nixos  (you can change it with 'passwd')"
echo " - Shared folder:    /media/nixos-config"
echo " - SSH (key-only):   ssh -p 2223 rubencm@127.0.0.1"
echo ""

if [[ "$START_AFTER_INSTALL" == true ]]; then
  echo "==> Starting '$VM_NAME'..."
  VBoxManage startvm "$VM_NAME"
else
  echo "You can start it from VirtualBox or by running:"
  echo "  VBoxManage startvm \"$VM_NAME\""
fi
