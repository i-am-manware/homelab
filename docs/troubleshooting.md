# Troubleshooting

First, look at what is running and what it says (change `nextcloud` to the app with the problem):

```bash
cd ~/homelab
sudo docker compose ps
sudo docker compose logs --tail 50 nextcloud
```

## A page will not open

- Wait 5 minutes. The first start is slow.
- Type `http://`, not `https://`.
- Is your device on the same Wi-Fi? Guest Wi-Fi often blocks this.
- Did the server's IP change? Run `hostname -I` and see [this guide](router-fixed-ip.md).
- `homelab.local` does not work on every device. Use the IP address.

## "port is already allocated" or "address already in use"

Something else uses that port. Find it (example: port 53):

```bash
sudo ss -tulpn | grep ':53 '
```

For port 53 on Ubuntu, run step 11 of the [main guide](../README.md#step-11-make-room-for-pi-hole).

## Nextcloud says "Access through untrusted domain"

Add the address you are using (replace `my-address`):

```bash
cd ~/homelab
sudo docker compose exec -u www-data nextcloud php occ config:system:set trusted_domains 20 --value=my-address
```

## Forgot your password

Your password is saved on the server:

```bash
grep APP_PASSWORD ~/homelab/.env
```

Changing it in `.env` later does **not** change the Nextcloud password. Change that one inside Nextcloud's settings.

## A database error after editing `.env`

Database passwords cannot be changed after the first start. Put the old value back.

## No internet after setting up Pi-hole

Your router points to the server, so the server must be on. Check `sudo docker compose ps`, or set the router's DNS back to "automatic".

## Immich is slow or crashes

It needs a lot of memory. Check with `free -h`. To switch it off, remove `immich` from `COMPOSE_PROFILES` in `~/homelab/.env`, then run:

```bash
cd ~/homelab
sudo docker compose --profile immich stop immich-server immich-machine-learning immich-redis immich-db
```

Immich's photo search also needs a CPU made after about 2012.

## Shared folder asks for a password again and again

Set it again with `sudo smbpasswd -a $USER`. On Windows, use `homelab\your-username` as the username.

## Start over

This stops the apps. Your files stay in `~/homelab`.

```bash
cd ~/homelab
sudo docker compose down
```

To **erase everything**, including every photo and file stored in your homelab (there is no undo):

```bash
cd ~/homelab && sudo docker compose down -v && cd ~ && sudo rm -rf ~/homelab
```
