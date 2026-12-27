# SixApps for Home Assistant and TrueNAS

| App | What it is for |
|---|---|
| **SixConnect** | A private encrypted network between your devices. Reach Home Assistant or your NAS from anywhere without opening it to the internet |
| **SixShare** | Shares and syncs folders with friends and your own devices, without a cloud |
| **Infrastructure server** | Your own server that helps devices find each other and relays when they cannot connect directly. Optional: most people do not need one |

All three need a 64-bit Intel or AMD computer (amd64). They do not run on a Raspberry Pi or other ARM device.

## Home Assistant

This needs Home Assistant OS, which has apps (called add-ons in older versions).

[![Add the repository to Home Assistant](https://my.home-assistant.io/badges/supervisor_add_addon_repository.svg)](https://my.home-assistant.io/redirect/supervisor_add_addon_repository/?repository_url=https%3A%2F%2Fgithub.com%2Fnor-os%2Fsixapps-apps)

Or by hand:

1. Open **Settings → Apps** and then the app store.
2. Open the menu with the three dots, choose **Repositories** and add `https://github.com/nor-os/sixapps-apps`.
3. Pick an app from **SixApps** and select **Install**.
4. Fill in the **Configuration** tab, then select **Start**.
5. Select **Open web UI**. Your browser warns once, because the app made its certificate itself.

Each app's **Documentation** tab has the next steps: [SixConnect](sixconnect/DOCS.md), [SixShare](sixshare/DOCS.md),
[infrastructure server](sixinfra/DOCS.md). New versions appear under **Settings → System → Updates**.

## TrueNAS

TrueNAS 24.10 and later cannot add other app catalogs. You paste a short file instead: see [truenas/README.md](truenas/README.md).

## Ports

| Port | App | Forward it on your router? |
|---|---|---|
| 6100/udp, 51820/udp | SixConnect | Not needed; it can make direct connections more likely |
| 8100/tcp | SixConnect's page | No |
| 6000/udp | SixShare | Only when friends connect to this device directly from the internet |
| 8445/tcp | SixShare's page | No |
| 6001/udp | Infrastructure server | Yes, when devices use it from outside |
| 8443/tcp | Infrastructure server, for devices that cannot use UDP | Optional |
| 8444/tcp | Infrastructure server's console | No |

## For maintainers

After a release: `python3 tools/check.py --set sixconnect 1.2.3 --registry`, add the version to that app's CHANGELOG.md, run
`bash tools/test.sh` on a Docker host and push. Push only once the image is public. A change here with the same image gets a
suffix in config.yaml and CHANGELOG.md, such as `1.2.3-1`.
