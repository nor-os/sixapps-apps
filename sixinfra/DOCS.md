# Infrastructure server

## Set up

1. You need a name or address your devices can reach. From the internet that is a DNS name that leads to your router,
   with **UDP port 6001** forwarded to Home Assistant.
2. On the **Configuration** tab enter that **host name** and choose a **password**. Add the names and IPv4 addresses you
   open Home Assistant under to **Console addresses**, without a port.
3. Start the app, select **Open web UI** and accept the certificate warning. Sign in as `admin` with the password.
4. Create an invitation under **Clients** and open it in SixConnect or SixShare. Without one, a device waits under
   **Waiting for approval** until you admit it.

## Devices that cannot use UDP

Some networks block UDP. Devices there use port 8443, for which they need a certificate they trust. Put one for your host
name in Home Assistant's `ssl` folder (the Let's Encrypt app does that), enter **Certificate file** and **Key file**,
and forward TCP port 8443. Restart the app after each renewal.

## Good to know

- Never forward port 8444: it is the console.
- UPnP on the console finds no router from inside this app. Forward the port yourself.
- Home Assistant backups contain the server's key. Keep them private, and restore one if you move the server: a server with
  a new key is refused by every device that knew the old one.
