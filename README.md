# 🏠 Homelab for Beginners

Turn an old laptop or PC into your own private Google Drive, Google Photos, Netflix, Spotify and ad blocker.

This repo goes with my YouTube video. You can set everything up in **one of two ways**:

| Way | Best for | Where to go |
| --- | --- | --- |
| **Run a script** (fastest) | You just want it working | [Ubuntu script guide](ubuntu/README.md) or [Arch script guide](arch/README.md) |
| **Do it by hand** | You want to understand what happens | [The step-by-step guide below](#step-by-step-guide-ubuntu) |

## What is in this repo

| File or folder | What it is |
| --- | --- |
| `README.md` | This page: the full manual guide for Ubuntu |
| `ubuntu/` | Setup script for Ubuntu, and how to use it |
| `arch/` | Setup script for Arch Linux, and how to use it |
| `common.sh` | The steps both scripts share (you never run this one) |
| `docker-compose.yml` | The "top secret file" that tells Docker which apps to run |
| `.env.example` | A sample settings and password file |
| `homepage/` | Ready-made settings for your home page |
| [`docs/connect-your-devices.md`](docs/connect-your-devices.md) | Use your apps from your phone, Windows and Mac |
| [`docs/router-fixed-ip.md`](docs/router-fixed-ip.md) | Stop your server's address from changing |
| [`docs/backup-and-update.md`](docs/backup-and-update.md) | Keep your data safe and your apps fresh |
| [`docs/second-drive.md`](docs/second-drive.md) | Store your files on another drive |
| [`docs/troubleshooting.md`](docs/troubleshooting.md) | Something broke? Start here |
| [`docs/cool-extras.md`](docs/cool-extras.md) | YouTube, coding from anywhere, and more |

## What you will get

| App | Replaces | Address |
| --- | --- | --- |
| [Homepage](https://gethomepage.dev) | A bookmarks bar for your apps | `http://SERVER-IP:3000` |
| [Nextcloud](https://nextcloud.com) | Google Drive | `http://SERVER-IP:8080` |
| [Immich](https://immich.app) | Google Photos | `http://SERVER-IP:2283` |
| [Jellyfin](https://jellyfin.org) | Netflix | `http://SERVER-IP:8096` |
| [Navidrome](https://www.navidrome.org) | Spotify | `http://SERVER-IP:4533` |
| [Pi-hole](https://pi-hole.net) | Ad blocker for your whole Wi-Fi | `http://SERVER-IP:8081/admin` |
| [Samba](https://www.samba.org) | Shared folders on Windows and Mac | `\\SERVER-IP\media` |
| [Tailscale](https://tailscale.com) | Access from anywhere | An app on your devices |

**Docker** is what runs most of these. Think of it as an app installer: you describe the apps you want in one file, and Docker downloads and runs each one in its own box.

## What you need

- A 64-bit Intel or AMD computer (most laptops and PCs from the last 10 years)
- **8 GB of RAM** recommended. With 4 GB, leave out Immich.
- At least 50 GB of free space, plus room for your own files
- **Ubuntu 24.04 or 26.04** already installed (Desktop or Server)
- Internet, and your computer plugged into power

---

# Step-by-step guide (Ubuntu)

**How to use this guide:** every grey box has a copy button at its top right. Copy the box, paste it into the terminal, and press **Enter**. Do the steps in order, in the **same terminal window**.

- Open the terminal with `Ctrl` + `Alt` + `T`.
- Paste in the terminal with `Ctrl` + `Shift` + `V`.
- When it asks for your password, type it and press Enter. **Nothing shows while you type.** That is normal.

## Step 1: Update your computer

```bash
sudo apt update && sudo apt upgrade -y
sudo apt install -y curl openssl avahi-daemon
```

## Step 2: Name your computer "homelab"

This lets you open `http://homelab.local` instead of remembering numbers. Skip it if you like your current name.

```bash
sudo hostnamectl set-hostname homelab
sudo sed -i 's/^127\.0\.1\.1.*/127.0.1.1 homelab/' /etc/hosts
sudo systemctl restart avahi-daemon
```

## Step 3: Stop it from falling asleep

A server has to stay awake, even with the laptop lid closed.

```bash
sudo mkdir -p /etc/systemd/logind.conf.d
printf '[Login]\nHandleLidSwitch=ignore\nHandleLidSwitchExternalPower=ignore\nHandleLidSwitchDocked=ignore\n' | sudo tee /etc/systemd/logind.conf.d/homelab.conf
sudo systemctl mask sleep.target suspend.target hibernate.target hybrid-sleep.target
```

## Step 4: Install Docker

This is Docker's official installer.

```bash
curl -fsSL https://get.docker.com | sudo sh
sudo systemctl enable --now docker
```

## Step 5: Create your folders

```bash
mkdir -p ~/homelab/{homepage,shared,media/{movies,tvshows,music}}
mkdir -p ~/homelab/data/{navidrome,pihole,jellyfin/{config,cache},nextcloud/{html,db},immich/{library,postgres,cache}}
cd ~/homelab
```

This is what you just made:

```text
homelab/
├── media/
│   ├── movies/     ← put your movies here
│   ├── tvshows/    ← put your shows here
│   └── music/      ← put your music here
├── shared/         ← a folder for anything else
├── homepage/       ← home page settings
└── data/           ← the apps keep their stuff here (do not touch)
```

## Step 6: Choose your password

This one password is for Nextcloud, Pi-hole and shared folders. Use **8 or more characters** and do not use the `'` character.

Run this, type your password, and press Enter:

```bash
read -r -s -p "Choose a password: " APP_PASSWORD; echo
```

## Step 7: Create the settings file

This saves your password and creates random passwords for the databases.

```bash
cd ~/homelab
cat > .env <<EOF
APP_PASSWORD='$APP_PASSWORD'
NEXTCLOUD_DB_PASSWORD=$(openssl rand -hex 24)
IMMICH_DB_PASSWORD=$(openssl rand -hex 24)
SERVER_NAME=$(hostname)
TZ=$(timedatectl show -p Timezone --value)
PUID=$(id -u)
PGID=$(id -g)
COMPOSE_PROFILES=homepage,nextcloud,immich,navidrome,jellyfin,pihole
EOF
chmod 600 .env
```

> **Want to skip an app?** Run `nano ~/homelab/.env`, delete its name from the last line, then press `Ctrl`+`O`, `Enter`, `Ctrl`+`X`.

## Step 8: Create the "top secret file"

Copy the whole box. It writes `docker-compose.yml` for you.

```bash
cd ~/homelab
cat > docker-compose.yml <<'EOF'
# The "top secret file". It tells Docker which apps to run and how.
# Passwords and settings live in the .env file next to this one.
# COMPOSE_PROFILES in .env decides which apps are switched on.
name: homelab

services:
  # ---------- Home page with links to all your apps ----------
  homepage:
    profiles: [homepage]
    image: ghcr.io/gethomepage/homepage:latest
    ports:
      - "3000:3000"
    environment:
      # Allows any address to open the home page. It only holds links.
      # If you add widgets with API keys, list your own addresses here instead.
      HOMEPAGE_ALLOWED_HOSTS: "*"
    volumes:
      - ./homepage:/app/config
    restart: unless-stopped

  # ---------- Nextcloud (your own Google Drive) ----------
  nextcloud:
    profiles: [nextcloud]
    image: nextcloud:35-apache
    ports:
      - "8080:80"
    environment:
      MYSQL_HOST: nextcloud-db
      MYSQL_DATABASE: nextcloud
      MYSQL_USER: nextcloud
      MYSQL_PASSWORD: ${NEXTCLOUD_DB_PASSWORD}
      REDIS_HOST: nextcloud-redis
      NEXTCLOUD_ADMIN_USER: admin
      NEXTCLOUD_ADMIN_PASSWORD: ${APP_PASSWORD}
      # Home network and Tailscale addresses, so a changed IP does not lock you out
      NEXTCLOUD_TRUSTED_DOMAINS: "localhost ${SERVER_NAME} *.local 192.168.*.* 10.*.*.* 172.*.*.* 100.*.*.* *.ts.net"
    volumes:
      - ./data/nextcloud/html:/var/www/html
    depends_on:
      nextcloud-db:
        condition: service_healthy
      nextcloud-redis:
        condition: service_started
    restart: unless-stopped

  nextcloud-cron:
    profiles: [nextcloud]
    image: nextcloud:35-apache
    entrypoint: /cron.sh
    volumes:
      - ./data/nextcloud/html:/var/www/html
    depends_on:
      - nextcloud
    restart: unless-stopped

  nextcloud-db:
    profiles: [nextcloud]
    image: mariadb:11.8
    command: --transaction-isolation=READ-COMMITTED
    environment:
      MARIADB_RANDOM_ROOT_PASSWORD: "yes"
      MARIADB_DATABASE: nextcloud
      MARIADB_USER: nextcloud
      MARIADB_PASSWORD: ${NEXTCLOUD_DB_PASSWORD}
    volumes:
      - ./data/nextcloud/db:/var/lib/mysql
    healthcheck:
      test: ["CMD", "healthcheck.sh", "--connect", "--innodb_initialized"]
      interval: 10s
      timeout: 5s
      retries: 30
    restart: unless-stopped

  nextcloud-redis:
    profiles: [nextcloud]
    image: redis:8-alpine
    restart: unless-stopped

  # ---------- Immich (your own Google Photos) ----------
  immich-server:
    profiles: [immich]
    image: ghcr.io/immich-app/immich-server:v4
    ports:
      - "2283:2283"
    environment:
      TZ: ${TZ}
      DB_HOSTNAME: immich-db
      DB_USERNAME: postgres
      DB_DATABASE_NAME: immich
      DB_PASSWORD: ${IMMICH_DB_PASSWORD}
      REDIS_HOSTNAME: immich-redis
    volumes:
      - ./data/immich/library:/data
      - ./data/immich/cache:/cache
      - /etc/localtime:/etc/localtime:ro
    depends_on:
      - immich-redis
      - immich-db
    restart: unless-stopped

  immich-machine-learning:
    profiles: [immich]
    image: ghcr.io/immich-app/immich-machine-learning:v4
    environment:
      TZ: ${TZ}
    volumes:
      - immich-model-cache:/cache
    restart: unless-stopped

  immich-redis:
    profiles: [immich]
    image: valkey/valkey:9
    healthcheck:
      test: redis-cli ping | grep -q PONG || exit 1
    restart: unless-stopped

  immich-db:
    profiles: [immich]
    image: ghcr.io/immich-app/postgres:19-vectorchord1.5.0
    environment:
      POSTGRES_USER: postgres
      POSTGRES_DB: immich
      POSTGRES_PASSWORD: ${IMMICH_DB_PASSWORD}
      POSTGRES_INITDB_ARGS: "--data-checksums"
    volumes:
      - ./data/immich/postgres:/var/lib/postgresql/data
    shm_size: 128mb
    restart: unless-stopped

  # ---------- Navidrome (your own Spotify) ----------
  navidrome:
    profiles: [navidrome]
    image: deluan/navidrome:latest
    user: "${PUID}:${PGID}"
    ports:
      - "4533:4533"
    environment:
      TZ: ${TZ}
    volumes:
      - ./data/navidrome:/data
      - ./media/music:/music:ro
    restart: unless-stopped

  # ---------- Jellyfin (your own Netflix) ----------
  jellyfin:
    profiles: [jellyfin]
    image: jellyfin/jellyfin:latest
    user: "${PUID}:${PGID}"
    ports:
      - "8096:8096"
    environment:
      TZ: ${TZ}
    volumes:
      - ./data/jellyfin/config:/config
      - ./data/jellyfin/cache:/cache
      - ./media:/media
    restart: unless-stopped

  # ---------- Pi-hole (ad blocker for your whole network) ----------
  pihole:
    profiles: [pihole]
    image: pihole/pihole:latest
    ports:
      - "53:53/tcp"
      - "53:53/udp"
      - "8081:80/tcp"
    environment:
      TZ: ${TZ}
      FTLCONF_webserver_api_password: ${APP_PASSWORD}
      FTLCONF_dns_listeningMode: ALL
    volumes:
      - ./data/pihole:/etc/pihole
    restart: unless-stopped

volumes:
  immich-model-cache:
EOF
```

## Step 9: Set up your home page

```bash
cd ~/homelab/homepage
cat > services.yaml <<'EOF'
- My Apps:
    - Nextcloud:
        icon: nextcloud.png
        href: http://homelab.local:8080
        description: Files
    - Immich:
        icon: immich.png
        href: http://homelab.local:2283
        description: Photos
    - Jellyfin:
        icon: jellyfin.png
        href: http://homelab.local:8096
        description: Movies and TV
    - Navidrome:
        icon: navidrome.png
        href: http://homelab.local:4533
        description: Music
    - Pi-hole:
        icon: pi-hole.png
        href: http://homelab.local:8081/admin
        description: Ad blocker
EOF
cat > settings.yaml <<'EOF'
title: My Homelab
theme: dark
color: slate
EOF
cat > custom.js <<'EOF'
// Makes every app link use the same address you used to open this page,
// so the links work at home (IP or .local) and away (Tailscale).
function fixLinks() {
  document.querySelectorAll('a[href^="http://homelab.local:"]').forEach(function (link) {
    var url = new URL(link.href);
    if (url.hostname !== window.location.hostname) {
      url.hostname = window.location.hostname;
      link.href = url.toString();
    }
  });
}
new MutationObserver(fixLinks).observe(document.documentElement, { childList: true, subtree: true });
fixLinks();
EOF
```

## Step 10: Download your apps

This downloads several GB, so give it some time.

```bash
cd ~/homelab
sudo docker compose pull
```

## Step 11: Make room for Pi-hole

Ubuntu already uses the "door" (port 53) that Pi-hole needs. This frees it. Skip this step if you removed Pi-hole.

```bash
sudo mkdir -p /etc/systemd/resolved.conf.d
printf '[Resolve]\nDNSStubListener=no\n' | sudo tee /etc/systemd/resolved.conf.d/homelab.conf
sudo ln -sf /run/systemd/resolve/resolv.conf /etc/resolv.conf
sudo systemctl restart systemd-resolved
```

## Step 12: Start everything 🚀

```bash
cd ~/homelab
sudo docker compose up -d
```

Check that everything is running. Each app should say `Up`:

```bash
sudo docker compose ps
```

## Step 13: Find your server's address

```bash
hostname -I | awk '{print $1}'
```

You get something like `192.168.1.50`. This is your **SERVER-IP**. Write it down.

## Step 14: Open your apps

Wait 2 to 5 minutes the first time. Then, on any device on the same Wi-Fi, open `http://SERVER-IP:3000`. That is your home page, with a link to everything.

| App | First visit |
| --- | --- |
| Nextcloud (`:8080`) | Log in with username `admin` and your password |
| Immich (`:2283`) | Click **Getting Started** and create your account |
| Jellyfin (`:8096`) | Follow the wizard. When it asks for media, add a **Movies** library with folder `/media/movies`, and a **Shows** library with folder `/media/tvshows` |
| Navidrome (`:4533`) | Create your account. Your music shows up by itself |
| Pi-hole (`:8081/admin`) | Log in with your password |

## Step 15: Share folders with Windows and Mac (Samba)

Install Samba:

```bash
sudo apt install -y samba
```

Add your two shared folders:

```bash
sudo tee -a /etc/samba/smb.conf <<EOF
# >>> homelab >>>
[media]
   path = $HOME/homelab/media
   read only = no
   valid users = $USER
   force user = $USER

[shared]
   path = $HOME/homelab/shared
   read only = no
   valid users = $USER
   force user = $USER
# <<< homelab <<<
EOF
```

Set the Samba password (type the same password twice):

```bash
sudo smbpasswd -a $USER
```

Restart Samba:

```bash
sudo systemctl restart smbd
```

Now open the folders from another computer:

- **Windows:** open File Explorer, click the address bar, type `\\SERVER-IP\media` and press Enter.
- **Mac:** open Finder, press `Cmd` + `K`, type `smb://SERVER-IP/media` and press Enter.

Your username is your Ubuntu username (run `whoami` to see it).

## Step 16: Use it from anywhere (Tailscale)

Tailscale is a free private network between your own devices. No router settings needed.

```bash
curl -fsSL https://tailscale.com/install.sh | sh
sudo tailscale up --accept-dns=false
```

A link appears. Open it and sign in. Then:

1. Install the Tailscale app on your phone or laptop ([download](https://tailscale.com/download)).
2. Sign in with the **same account**.
3. Get your server's Tailscale address:

```bash
tailscale ip -4
```

It starts with `100.`. Use it in place of SERVER-IP when you are away, for example `http://100.x.y.z:3000`.

## Step 17: Stop the address from changing

Your router may give your server a new IP address one day. Your apps keep running, but your bookmarks and ad blocker would point to the old address. Fix it once: **[follow this short guide](docs/router-fixed-ip.md)**.

## Step 18: Turn on ad blocking for your home

After step 17, set your router's **DNS server** to your SERVER-IP. It is usually found under **LAN**, **DHCP** or **DNS** settings.

- Leave the second DNS box empty, or some ads will slip through.
- If your server is switched off, websites will stop loading. Put the router's DNS back to "automatic" to fix that.
- Just want to try it on one device? Change the DNS in that device's Wi-Fi settings instead.
- Pi-hole cannot block YouTube video ads. [Here is why](docs/cool-extras.md).

## Restart once, and you are done 🎉

```bash
sudo reboot
```

Your apps start by themselves every time the computer turns on.

---

## Everyday commands

Run these from inside your homelab folder (`cd ~/homelab`).

| I want to... | Command |
| --- | --- |
| See what is running | `sudo docker compose ps` |
| Stop everything | `sudo docker compose down` |
| Start everything | `sudo docker compose up -d` |
| Restart one app | `sudo docker compose restart jellyfin` |
| See why an app is unhappy | `sudo docker compose logs --tail 50 nextcloud` |
| Update the apps | [Read this first](docs/backup-and-update.md) |

## A word on safety

These addresses use plain `http` and are meant for your home network and Tailscale. **Do not "port forward" them on your router.** That would put your apps on the open internet.

Stuck? See [troubleshooting](docs/troubleshooting.md), or paste the error into your pet AI.

## License

[MIT](LICENSE). Each app has its own license.
