# Stop your server's address from changing

Your router hands out IP addresses, and may change your server's one day. You can tell it to always give your server the same one.

## 1. Find your server's MAC address

A MAC address is your device's permanent ID. Run this on the server:

```bash
dev=$(ip route show default | awk '{print $5; exit}')
echo "MAC address: $(cat /sys/class/net/$dev/address)"
echo "IP address:  $(ip -4 -o addr show $dev | awk '{print $4}' | cut -d/ -f1 | head -n1)"
echo "Router:      $(ip route show default | awk '{print $3; exit}')"
```

## 2. Open your router's page

Type the **Router** address from above into your browser. The username and password are often printed on a sticker on the router. `admin` / `admin` or `admin` / `password` are also common. (If yours still uses one of those, change it.)

## 3. Find the setting

Every router names it differently. Look for one of these:

- DHCP Reservation
- DHCP Binding
- Address Reservation
- Static Lease

It is often under **LAN** or **DHCP**.

## 4. Add your server

Enter the MAC address and IP address from step 1, save, and restart the router if it asks.

It can be a bit of a treasure hunt. If you cannot find it, search for your router's model name plus "DHCP reservation", or ask your pet AI.
