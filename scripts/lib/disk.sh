# shellcheck shell=bash
# External media disk, meant to be sourced after common.sh.

FSTAB=/etc/fstab

# Mount a USB disk at the given path, now and at every boot. Do nothing if
# something is already mounted there or no USB disk is connected. Ask which one
# to use if there are several. Disks are never formatted.
setup_media_disk() {
  local target=$1 parts=() part choice i
  [[ $target =~ ^/[A-Za-z0-9._/-]+$ ]] || die "MEDIA_DISK must be an absolute path without spaces, got: $target"

  if findmnt --mountpoint "$target" >/dev/null; then
    log "Media disk is already mounted at $target"
    create_media_folders "$target"
    return
  fi
  if awk -v t="$target" '$1 !~ /^#/ && $2 == t {found = 1} END {exit !found}' "$FSTAB"; then
    if sudo mount "$target"; then
      log "Media disk mounted at $target"
      create_media_folders "$target"
    else
      log "The media disk configured in $FSTAB is not available, skipping it"
    fi
    return
  fi

  while IFS= read -r part; do
    parts+=("$part")
  done < <(usb_partitions)
  if [[ ${#parts[@]} -eq 0 ]]; then
    log "No USB disk to mount"
    return
  fi

  choice=1
  if [[ ${#parts[@]} -gt 1 ]]; then
    if [[ ! -t 0 ]]; then
      log "Several USB disks found: run this in a terminal to choose one"
      return
    fi
    log "Several USB disks found:"
    for i in "${!parts[@]}"; do
      printf '  %d) %s\n' "$((i + 1))" "$(describe_partition "${parts[i]}")" >&2
    done
    read -r -p "Which one holds the media? [1-${#parts[@]}, Enter to skip] " choice
    if [[ -z $choice ]]; then
      log "No media disk chosen"
      return
    fi
    [[ $choice =~ ^[1-9][0-9]?$ && $choice -le ${#parts[@]} ]] || die "not a valid choice: $choice"
  fi
  mount_media_disk "${parts[choice - 1]}" "$target"
}

# Print the USB partitions that can be mounted. Disks in use by the system are
# left out; the ones opened by the desktop under /media are not.
usb_partitions() {
  local disk part tran
  while read -r disk tran; do
    [[ $tran == usb ]] || continue
    ! lsblk -nro MOUNTPOINTS "$disk" | sed 's/\\x0a/\n/g' | grep -v '^$' | grep -qv '^/media/' || continue
    while IFS= read -r part; do
      # Skip the small EFI partition that some systems add.
      [[ $(lsblk -dnro PARTTYPE "$part") != c12a7328-f81f-11d2-ba4b-00a0c93ec93b ]] || continue
      case $(lsblk -dnro FSTYPE "$part") in
        ext4 | xfs | btrfs | vfat | exfat | ntfs) echo "$part" ;;
      esac
    done < <(lsblk -nrpo NAME "$disk")
  done < <(lsblk -dnrpo NAME,TRAN)
}

describe_partition() {
  lsblk -dnpo NAME,SIZE,FSTYPE,LABEL "$1"
}

mount_media_disk() {
  local part=$1 target=$2 fstype uuid mountpoint pass=0
  local options=defaults,nofail,x-systemd.device-timeout=30,x-systemd.before=docker.service
  fstype=$(lsblk -dnro FSTYPE "$part")
  uuid=$(lsblk -dnro UUID "$part")
  [[ -n $uuid ]] || die "$part has no UUID"

  case $fstype in
    ext4) pass=2 ;;
    vfat | exfat | ntfs) options+=,uid=$(id -u),gid=$(id -g),umask=022 ;;
  esac
  if [[ $fstype == vfat ]]; then
    options+=,utf8 # otherwise accented file names are unreadable
    log "Note: $part is FAT32, so it cannot hold files larger than 4 GB"
  fi
  [[ $fstype != ntfs ]] || fstype=ntfs3

  mountpoint=$(findmnt -nro TARGET --source "$part" || true)
  if [[ -n $mountpoint ]]; then
    sudo umount "$part" || die "$part is in use: close the programs using it and try again"
  fi

  sudo mkdir -p "$target"
  sudo cp -p "$FSTAB" "$FSTAB.home-server.bak"
  printf 'UUID=%s %s %s %s 0 %s\n' "$uuid" "$target" "$fstype" "$options" "$pass" | sudo tee -a "$FSTAB" >/dev/null
  sudo systemctl daemon-reload
  if ! sudo mount "$target"; then
    sudo cp -p "$FSTAB.home-server.bak" "$FSTAB"
    sudo systemctl daemon-reload
    die "could not mount $part, $FSTAB was restored"
  fi
  log "$part mounted at $target"
  create_media_folders "$target"
}

# Docker cannot create these itself on FAT32, exFAT and NTFS, which have no file
# owners.
create_media_folders() {
  local dir
  for dir in library library/movies library/shows jellyfin-cache; do
    [[ -d $1/$dir ]] || sudo install -d -o "$(id -u)" -g "$(id -g)" "$1/$dir"
  done
}
