# Store your files on a second drive

Do this **after** your homelab is working. These steps move your media (movies, shows, music) to another drive.

> ⚠️ This assumes the drive is already formatted as **ext4** and empty. Formatting erases everything, so use the **Disks** app carefully and pick the right drive.

## 1. Find the drive

```bash
lsblk -o NAME,SIZE,FSTYPE,UUID,MOUNTPOINT
```

Find your drive by its size and copy its **UUID**.

## 2. Mount it at every startup

Put your UUID in the first line:

```bash
UUID=PASTE-YOUR-UUID-HERE
sudo mkdir -p /mnt/storage
echo "UUID=$UUID /mnt/storage ext4 defaults,nofail 0 2" | sudo tee -a /etc/fstab
sudo systemctl daemon-reload
sudo mount -a
findmnt /mnt/storage
```

The last command must show your drive. If it shows nothing, stop here and check the UUID.

## 3. Move your media

```bash
cd ~/homelab
sudo docker compose down
sudo mkdir -p /mnt/storage/media
sudo cp -a media/. /mnt/storage/media/
mv media media.old
ln -s /mnt/storage/media media
sudo chown -R $(id -u):$(id -g) /mnt/storage/media
sudo docker compose up -d
```

## 4. Let Samba follow the move

```bash
sudo sed -i "s|path = $HOME/homelab/media|path = /mnt/storage/media|" /etc/samba/smb.conf
sudo systemctl restart smbd 2>/dev/null || sudo systemctl restart smb
```

When you are sure everything is there, delete the old copy with `rm -r ~/homelab/media.old`.
