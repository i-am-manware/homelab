# Backup and update

## Backup

A homelab is not a backup. If the drive dies, your photos die with it. Keep a copy on another drive.

Plug in a USB drive, find where it is (usually `/media/YOUR-NAME/DRIVE-NAME`), and change the first line:

```bash
BACKUP=/media/$USER/MY-DRIVE/homelab-backup
cd ~/homelab
sudo docker compose stop
sudo mkdir -p "$BACKUP" && sudo cp -a ~/homelab/. "$BACKUP"/
sudo docker compose start
```

The apps are stopped first so their databases are copied safely. Use a drive formatted as **ext4**, or file permissions will be lost.

## Update your system

Ubuntu:

```bash
sudo apt update && sudo apt upgrade -y
```

Arch:

```bash
sudo pacman -Syu
```

## Update your apps

Back up first. Then:

```bash
cd ~/homelab
sudo docker compose pull
sudo docker compose up -d
sudo docker image prune -f
```

## Big version jumps

Nextcloud (`35`), Immich (`v4`) and MariaDB (`11.8`) stay on a fixed major version, so an update cannot surprise you.

- **Nextcloud:** move up **one** number at a time (35 to 36, never 35 to 37). Change both Nextcloud lines in `docker-compose.yml`.
- **Immich:** read the [release notes](https://github.com/immich-app/immich/releases) before changing `v4`.
