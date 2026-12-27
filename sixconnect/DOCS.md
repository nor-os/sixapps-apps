# SixConnect

## Set up

1. On the **Configuration** tab choose a **password**. If you open Home Assistant under another name than
   `homeassistant.local`, add it to **Addresses** with the port, such as `ha.fritz.box:8100`.
2. Start the app and select **Open web UI**. Accept the certificate warning. To check it first, compare the
   fingerprint with the one on the **Log** tab.
3. Sign in with the password. Create a network, or join one with an invitation link.

## Reach Home Assistant from your other devices

1. In SixConnect on this page, share a service in your network: port `8123`, forwarded to Home Assistant's address in your
   home network, such as `192.168.1.20:8123`.
2. Install SixConnect on your phone or computer and join the same network.
3. Open the service from the member list there.

## Good to know

- The app cannot use `127.0.0.1` for Home Assistant: that is the app itself. Use the address in your home network.
- Everything is in the app's data, including this device's key. Home Assistant backups contain it, so keep them private.
  Do not run a backup of it on two devices at once.
- The name is used at the first start only. Change it later on SixConnect's page.
- **Page does not open under a name:** the name is not in **Addresses**.
