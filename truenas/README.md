# SixApps on TrueNAS

For TrueNAS 24.10 and later. It has no way to add another app catalog, so you paste a file for each app.

| App | File | Page after the start |
|---|---|---|
| SixConnect | [sixconnect.yaml](sixconnect.yaml) | `https://NAS:8100` |
| SixShare | [sixshare.yaml](sixshare.yaml) | `https://NAS:8445` |
| Infrastructure server | [sixinfra.yaml](sixinfra.yaml) | `https://NAS:8444` |

## Install

1. Under **Datasets** create a dataset for the app, such as `apps/sixconnect` on the pool `tank`. Leave its permissions as
   they are: the app sets them at each start.
2. Open **Apps → Discover Apps**, then the menu with the three dots and **Install via YAML**.
3. Enter the name `sixconnect`, `sixshare` or `sixinfra`, and paste the file from the table.
4. Change what the top of the file names: `/mnt/tank` to your pool, and `nas.local` to the name you open TrueNAS under.
5. Select **Save**, wait until the app is running and open its page. Your browser warns once, because the app made its
   certificate itself.

The small container `permissions` ends after a second. That is normal.

## First sign-in

**SixConnect** asks for a token. Show it under **System → Shell**, then choose a password on the page:

```
sudo cat /mnt/tank/apps/sixconnect/node/startup-token
```

**SixShare** asks for a token too. It is in the app's log: select the app, then **View Logs** of the container `sixshare`, and
find `STARTUP_TOKEN=`. Then create an identity and write down its recovery phrase.

**Infrastructure server**: sign in as `admin`. The password was made at the first start:

```
sudo cat /mnt/tank/apps/sixinfra/admin-password
```

Its other steps are those of [Home Assistant](../sixinfra/DOCS.md#set-up): forward UDP port 6001 and create an invitation.

## Your NAS's shares in SixConnect

On SixConnect's page share a service in your network: port `445`, forwarded to the NAS's own address, such as `192.168.1.10:445`. Members
then open the NAS as a network drive.

## Your datasets in SixShare

Add a line under `volumes:` of the service `sixshare`, such as `- /mnt/tank/media:/shares/media`. SixShare then sees the folder as
`/shares/media`. It runs as its own user, whose number this shows:

```
sudo docker run --rm --entrypoint id registry.sixapps.tech/sixshare:1.0.6 -u
```

Give that user number access to the dataset under **Datasets → Permissions**: read to share it, modify to receive files.

## Update

TrueNAS does not offer updates for pasted apps. Take a snapshot of the dataset, select **Edit** on the app, replace the version after
`registry.sixapps.tech/...:` in every place and save. This page's files always name the newest version.

## Backup

The dataset holds the device's identity and key. Keep copies private, and do not run one copy on two devices at once. Deleting the app
in TrueNAS leaves the dataset.
