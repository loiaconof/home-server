# Media disk

The `jellyfin` stack reads its library from an external disk, mounted at `/mnt/media`. To use another path, set `MEDIA_DISK` in `.env`.

## Mount it

1. Connect the disk to a USB port of the server.
2. Run `scripts/local/bootstrap.sh`. It mounts the disk, now and at every boot, and creates the folders that Jellyfin needs, such as `library/movies` and `library/shows`. If there are several disks, it asks which one to use.
3. Add `jellyfin` to `ENABLED_STACKS` in `.env` and run `scripts/local/deploy.sh`.

In Jellyfin, the folders appear as `/media/movies` and `/media/shows`.

The files already on the disk are kept: `bootstrap.sh` never formats anything. The server also starts without the disk, but Jellyfin does not.

## Format it (optional)

ext4 is the best choice for a disk that stays on the server. FAT32 cannot hold files larger than 4 GB. **Formatting erases everything on the disk.** On the server, before running `bootstrap.sh`:

```bash
lsblk -o NAME,SIZE,FSTYPE,LABEL,MODEL,MOUNTPOINTS   # find the partition, such as sda1
sudo umount /dev/sda1                               # only if it is mounted
sudo mkfs.ext4 -L media /dev/sda1
```

## Replace it

1. Stop Jellyfin: remove `jellyfin` from `ENABLED_STACKS` and deploy.
2. On the server, run `sudo umount /mnt/media` and delete the `/mnt/media` line from `/etc/fstab`.
3. Connect the new disk and follow the steps above.
