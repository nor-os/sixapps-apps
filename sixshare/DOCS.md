# SixShare

## Set up

1. If you open Home Assistant under another name than `homeassistant.local`, add it to **Addresses** on the
   **Configuration** tab with the port, such as `ha.fritz.box:8445`.
2. Start the app. On the **Log** tab find the line `STARTUP_TOKEN=` and copy what follows it.
3. Select **Open web UI**, accept the certificate warning and enter the token.
4. Create an identity, write down its recovery phrase and choose a password. From now on you sign in with the password.

## Folders

| Folder in SixShare | In Home Assistant | SixShare can |
|---|---|---|
| `/share/sixshare` | `share/sixshare`, made at the first start | read and write |
| `/share`, `/media` | your shared files and media | read |
| `/data/sixshare` | the app's own data | read and write |

To let SixShare receive or sync files, use a folder in `/share/sixshare`.

## Good to know

- Friends on the internet reach you directly only when UDP port 6000 is forwarded on your router and **Public host name**
  is set. SixShare can also use an infrastructure server.
- The app's data holds your identity and its key. Home Assistant backups contain it, so keep them private.
- **403 on the page:** the name is not in **Addresses**, or its port is wrong.
