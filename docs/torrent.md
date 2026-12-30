# Torrent downloads

The `torrent` stack runs qBittorrent behind a VPN. Peers see the address of the VPN server, not yours, and no port is opened on the router.

- Gluetun connects to the VPN and blocks everything that would leave outside it. If the VPN goes down, downloads stop.
- qBittorrent has no other network, and only uses the VPN interface.
- It can only write to the `library` folder of the media disk, and cannot reach the server or the other stacks.
- UPnP and NAT-PMP, which open ports on the router, are turned off on every start.

Only qBittorrent uses the VPN, not the browser you search with. A VPN does not make it legal to share protected works. Enabling the stack also accepts the legal notice of qBittorrent: you are responsible for what you share.

## Set it up

1. Mount the [media disk](media-disk.md).
2. Get the WireGuard private key of your VPN. For NordVPN, create an access token in your Nord Account, under the manual setup of NordVPN. Then run this on your computer and paste the token, which is not displayed:

   ```bash
   read -rs TOKEN
   curl -fsS -K - https://api.nordvpn.com/v1/users/services/credentials <<<"user = \"token:$TOKEN\"" |
     tr -d '\\' | sed -n 's/.*"nordlynx_private_key":"\([^"]*\)".*/\1/p'
   unset TOKEN
   ```

3. In `.env`, set `VPN_PRIVATE_KEY` to that key and `TORRENT_PASSWORD` to a new password, both in single quotes. Add `torrent` to `ENABLED_STACKS`.
4. Run `scripts/local/deploy.sh`.
5. **Before the first download**, check that nothing leaves outside the VPN:

   ```bash
   scripts/local/connect.sh /opt/home-server/scripts/server/vpn-check.sh
   ```

   Run it again after changing the VPN settings.

## Use it

Open `https://<host>/torrent` and log in as `admin`. Add a magnet link and choose a category:

| Category | Folder | In Jellyfin |
|---|---|---|
| `movies` | `library/movies` | Films |
| `shows` | `library/shows` | Series |
| none | `library/other` | Not shown |

Unfinished files stay in `library/incomplete`. By default, downloads are limited to 5 MB/s and uploads to 0.5 MB/s, and sharing stops once you have uploaded as much as you downloaded. You can change this in the web interface.

Only download videos, from sources you trust. Never open programs or password-protected archives.
