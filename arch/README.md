# Arch Linux setup script

One script sets up your whole homelab on an up-to-date **Arch Linux** (64-bit Intel/AMD), with a user that can use `sudo`.

## 1. Download this repo

```bash
sudo pacman -Syu --needed git
git clone https://github.com/i-am-manware/homelab.git ~/homelab-setup
cd ~/homelab-setup
```

## 2. Run the script

```bash
bash arch/setup.sh
```

Do **not** put `sudo` in front.

> If it says your kernel was updated, restart (`sudo reboot`) and run it again. This is normal on Arch.

## 3. Answer a few questions

Press **Enter** to accept the answer shown in capitals.

| Question | What it means |
| --- | --- |
| Install ALL apps? | Say `n` to pick apps one by one |
| Set up Samba? | Shared folders for Windows and Mac |
| Set up Tailscale? | Use your apps away from home |
| Rename to 'homelab'? | Lets you open `http://homelab.local:3000` |
| Stop sleeping? | Keeps the server awake with the lid closed |
| Password | For Nextcloud, Pi-hole and shared folders |

## 4. The two things you do yourself

- **Tailscale:** near the end a link appears. Open it and sign in.
- **Accounts:** open Immich, Jellyfin and Navidrome in your browser and create your account. For Jellyfin, add the folders `/media/movies` and `/media/tvshows`.

## 5. Finish

The script shows all your addresses and saves them to `~/homelab/MY-HOMELAB.txt`. Then:

1. Restart once: `sudo reboot`
2. [Stop your server's address from changing](../docs/router-fixed-ip.md)
3. Turn on ad blocking: [step 18 of the main guide](../README.md#step-18-turn-on-ad-blocking-for-your-home)
4. [Connect your devices](../docs/connect-your-devices.md)

## Something went wrong?

Read the message in red, then run the script again. It is safe to re-run. Still stuck? See [troubleshooting](../docs/troubleshooting.md).

**Using a firewall?** Allow Samba (`445/tcp`) and mDNS (`5353/udp`). The script does this only for `ufw`.
