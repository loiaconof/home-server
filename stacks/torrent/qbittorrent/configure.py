"""Prepare the qBittorrent configuration, then run the given command."""

import base64
import configparser
import hashlib
import json
import os
import sys
from pathlib import Path

CONFIG = Path("/config/qBittorrent/config")
DOWNLOADS = "/downloads"

# Write files as the owner of the library folder.
owner = os.stat(DOWNLOADS)
if owner.st_uid == 0:
    sys.exit("the library folder belongs to root: run bootstrap.sh to create it")
os.environ.update(PUID=str(owner.st_uid), PGID=str(owner.st_gid))

password = Path("/run/secrets/qbittorrent_password").read_text().strip()
if not password:
    sys.exit("TORRENT_PASSWORD is empty: set it in .env")
salt = os.urandom(16)
key = hashlib.pbkdf2_hmac("sha512", password.encode(), salt, 100_000)
password_hash = ":".join(base64.b64encode(part).decode() for part in (salt, key))

# Applied at every start, whatever was changed in the web interface.
ENFORCED = {
    "BitTorrent": {
        # Second protection besides the firewall: only use the VPN interface.
        r"Session\Interface": "tun0",
        r"Session\InterfaceName": "tun0",
        r"Session\LSDEnabled": "false",
    },
    # Never ask the router to open a port (UPnP and NAT-PMP).
    "Network": {"PortForwardingEnabled": "false"},
    "WebUI": {
        "UseUPnP": "false",
        "Port": "8080",
        "Username": "admin",
        "Password_PBKDF2": f'"@ByteArray({password_hash})"',
        "AuthSubnetWhitelistEnabled": "false",
        # Lets it see the address of the real client behind the proxy.
        "ReverseProxySupportEnabled": "true",
        "TrustedReverseProxiesList": "172.30.54.0/29",
    },
}
# Only for the first start: can be changed in the web interface.
INITIAL = {
    "BitTorrent": {
        r"Session\DefaultSavePath": f"{DOWNLOADS}/other",
        r"Session\TempPath": f"{DOWNLOADS}/incomplete",
        r"Session\TempPathEnabled": "true",
        # Move files to the folder of their category.
        r"Session\DisableAutoTMMByDefault": "false",
        # KiB/s
        r"Session\GlobalDLSpeedLimit": "5120",
        r"Session\GlobalUPSpeedLimit": "512",
        # Stop sharing after uploading as much as was downloaded.
        r"Session\GlobalMaxRatio": "1",
    },
    "Meta": {"MigrationVersion": "9999"},
}

CONFIG.mkdir(parents=True, exist_ok=True)
file = CONFIG / "qBittorrent.conf"
first_start = not file.exists()
config = configparser.RawConfigParser(delimiters="=", strict=False)
config.optionxform = str
if not first_start:
    config.read(file, encoding="utf-8")
for settings in (INITIAL, ENFORCED) if first_start else (ENFORCED,):
    for section, values in settings.items():
        if not config.has_section(section):
            config.add_section(section)
        for name, value in values.items():
            config.set(section, name, value)
temporary = file.with_suffix(".new")
with temporary.open("w", encoding="utf-8") as output:
    config.write(output, space_around_delimiters=False)
temporary.replace(file)
# Left by a crash. qBittorrent would load it instead of the file above.
(CONFIG / "qBittorrent_new.conf").unlink(missing_ok=True)

categories = CONFIG / "categories.json"
if not categories.exists():
    names = ("movies", "shows")
    categories.write_text(
        json.dumps({name: {"save_path": f"{DOWNLOADS}/{name}"} for name in names})
    )

os.execv(sys.argv[1], sys.argv[1:])
