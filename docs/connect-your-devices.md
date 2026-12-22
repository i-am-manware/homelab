# Connect your devices

Replace `SERVER-IP` with your server's address. Away from home, turn on Tailscale and use the `100.` address instead.

## Files (Nextcloud)

- **Phone:** install **Nextcloud** from your app store. Server address: `http://SERVER-IP:8080`.
- **Windows or Mac:** install the [Nextcloud desktop app](https://nextcloud.com/install/#install-clients). Your files then appear in File Explorer or Finder like a normal folder. This is the easiest way.
- **Mac without an app:** in Finder press `Cmd` + `K` and enter `http://SERVER-IP:8080/remote.php/dav/files/admin/`.

## Photos (Immich)

Install **Immich** on your phone. Server address: `http://SERVER-IP:2283`. Then turn on **Backup** to upload your camera photos automatically.

## Movies and TV (Jellyfin)

Install **Jellyfin** on your phone or TV, or just use the browser. Server address: `http://SERVER-IP:8096`.

Put files in the `movies` and `tvshows` folders. Jellyfin finds them best when named like this:

```text
movies/Big Buck Bunny (2008)/Big Buck Bunny (2008).mkv
tvshows/My Show (2020)/Season 01/My Show S01E01.mkv
```

## Music (Navidrome)

Use any app that supports **Subsonic**, such as Symfonium or Tempo (Android), or Amperfy (iPhone). Server address: `http://SERVER-IP:4533`.

## Copy files to your server

- **Windows:** type `\\SERVER-IP\media` in the File Explorer address bar, then drag and drop. To keep it, right-click **This PC** and choose **Map network drive**.
- **Mac:** Finder, `Cmd` + `K`, `smb://SERVER-IP/media`.

## Ad blocking away from home

1. Open the [Tailscale admin page](https://login.tailscale.com/admin/dns).
2. Under **Nameservers**, add a custom one with your server's `100.` address.
3. Turn on **Override local DNS**.
