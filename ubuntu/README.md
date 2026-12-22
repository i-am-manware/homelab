# Ubuntu setup script

One script sets up your whole homelab. Works on **Ubuntu 24.04 and 26.04** (Desktop or Server), 64-bit Intel/AMD.

## 1. Open the terminal

Press `Ctrl` + `Alt` + `T`. Paste with `Ctrl` + `Shift` + `V`.

## 2. Download this repo

```bash
sudo apt update && sudo apt install -y git
git clone https://github.com/i-am-manware/homelab.git ~/homelab-setup
cd ~/homelab-setup
```

## 3. Run the script

```bash
bash ubuntu/setup.sh
```

Do **not** put `sudo` in front.

## 4. Answer a few questions

Press **Enter** to accept the answer shown in capitals. All questions come first, then you can walk away.

| Question | What it means |
| --- | --- |
| Install ALL apps? | Say `n` to pick apps one by one |
| Set up Samba? | Shared folders for Windows and Mac |
| Set up Tailscale? | Use your apps away from home |
| Rename to 'homelab'? | Lets you open `http://homelab.local:3000` |
| Stop sleeping? | Keeps the server awake with the lid closed |
| Password | For Nextcloud, Pi-hole and shared folders |

## 5. The two things you do yourself

- **Tailscale:** near the end a link appears. Open it and sign in.
- **Accounts:** open Immich, Jellyfin and Navidrome in your browser and create your account. For Jellyfin, add the folders `/media/movies` and `/media/tvshows`.

## 6. Finish

The script shows all your addresses and saves them to `~/homelab/MY-HOMELAB.txt`. Then:

1. Restart once: `sudo reboot`
2. [Stop your server's address from changing](../docs/router-fixed-ip.md)
3. Turn on ad blocking: [step 18 of the main guide](../README.md#step-18-turn-on-ad-blocking-for-your-home)
4. [Connect your devices](../docs/connect-your-devices.md)

## What the script does

1. Updates Ubuntu and installs Docker, Samba and Avahi
2. Creates your folders in `~/homelab`
3. Writes your settings and random database passwords to `~/homelab/.env`
4. Frees port 53 for Pi-hole
5. Downloads and starts your apps
6. Sets up shared folders and Tailscale

## Something went wrong?

Read the message in red, then run the script again. It is safe to re-run, and it keeps your files and passwords. Still stuck? See [troubleshooting](../docs/troubleshooting.md).

To add an app you skipped, edit the `COMPOSE_PROFILES` line with `nano ~/homelab/.env`, then run `cd ~/homelab && sudo docker compose up -d`.
