# lucid app module: Syncthing (peer-to-peer file sync)
APP_DESC="Syncthing - peer-to-peer file sync and backup"
APP_PKGS="syncthing"
APP_SERVICES="syncthing"
APP_PORTS="tcp 22000
udp 22000
udp 21027"
APP_NOTES="The web UI binds to 127.0.0.1:8384 by default.
Access it over an SSH tunnel:
  ssh -L 8384:127.0.0.1:8384 user@<server-ip>  ->  http://localhost:8384"
