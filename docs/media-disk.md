# Media disk

The `jellyfin` stack reads its library from an external disk, mounted at `/mnt/media`. To use another path, set `MEDIA_DISK` in `.env`. Run these steps on the server, once.

1. Connect the disk to a USB 3 port and find its partition, such as `sda1`:

   ```bash
   lsblk -o NAME,SIZE,FSTYPE,LABEL,MOUNTPOINTS
   ```

2. Only for a new disk, format it. **This erases everything on it**, so check the name twice:

   ```bash
   sudo mkfs.ext4 -L media /dev/sda1
   ```

   To keep a disk that already has files, skip this step.

3. Get its `UUID` and `TYPE`:

   ```bash
   sudo blkid /dev/sda1
   ```

4. Add this line to `/etc/fstab`, replacing `<UUID>` and `<TYPE>`. With `nofail` the server starts even without the disk:

   ```text
   UUID=<UUID>  /mnt/media  <TYPE>  defaults,nofail,x-systemd.device-timeout=30,x-systemd.before=docker.service  0  2
   ```

5. Mount it and create the library folders:

   ```bash
   sudo mkdir -p /mnt/media
   sudo systemctl daemon-reload
   sudo mount /mnt/media
   findmnt /mnt/media
   sudo mkdir -p /mnt/media/library/movies /mnt/media/library/shows
   ```

   Continue only if `findmnt` shows the disk: otherwise the folders would end up on the system disk.

6. In `.env` add `jellyfin` to `ENABLED_STACKS`, then run `scripts/local/deploy.sh`.

In Jellyfin, the folders appear as `/media/movies` and `/media/shows`.
