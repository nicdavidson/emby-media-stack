# Emby Media Stack

A complete, production-ready Docker Compose stack for automated media management with Emby, featuring both torrent and Usenet support, all behind a VPN with Traefik reverse proxy.

## Features

- **Media Server**: Emby for streaming your media library
- **Automated Downloads**:
  - Sonarr for TV shows
  - Radarr for movies
  - Prowlarr for unified indexer management
- **Download Clients**:
  - qBittorrent for torrents (behind VPN)
  - SABnzbd for Usenet (behind VPN)
- **VPN Protection**: All download traffic routed through Gluetun VPN
- **Reverse Proxy**: Traefik for easy subdomain access
- **Request Management**: Ombi/Overseerr for user requests
- **Dashboard**: Heimdall for unified access to all services

## Stack Components

| Service | Purpose | Access |
|---------|---------|--------|
| **Emby** | Media server | `http://emby.${DOMAIN}` or `:8096` |
| **Sonarr** | TV show automation | `http://sonarr.${DOMAIN}` |
| **Radarr** | Movie automation | `http://radarr.${DOMAIN}` |
| **Prowlarr** | Indexer manager | `http://media-stack.${DOMAIN}:9696` |
| **qBittorrent** | Torrent client | `http://media-stack.${DOMAIN}:8080` |
| **SABnzbd** | Usenet client | `http://media-stack.${DOMAIN}:8081` |
| **Ombi** | Request management | `http://ombi.${DOMAIN}` |
| **Traefik** | Reverse proxy | `http://traefik.${DOMAIN}` |
| **Heimdall** | Dashboard | `http://media-stack.${DOMAIN}` |

## Prerequisites

- **Docker** and **Docker Compose** installed
- **VPN subscription** with WireGuard or OpenVPN support
  - Recommended: ProtonVPN, NordVPN, Mullvad
- **Domain or local DNS** for subdomain routing
  - Option 1: Local DNS (e.g., Pi-hole, router DNS)
  - Option 2: Public domain with Cloudflare/DNS provider
- **Storage**: NFS mount or local storage for media files
- **Usenet Provider** (optional): Newshosting, Eweka, etc.
- **Usenet Indexer** (optional): NZBgeek, NZB Finder, etc.

## Quick Start

### 1. Clone and Configure

```bash
git clone <your-repo-url> emby-media-stack
cd emby-media-stack

# Copy example environment file
cp .env.example .env

# Edit configuration
nano .env
```

### 2. Configure Environment Variables

Edit `.env` with your settings:

```bash
# Your domain
DOMAIN=media.home.example.com

# VPN Configuration (see VPN Setup section below)
VPN_SERVICE_PROVIDER=custom
VPN_TYPE=wireguard
WIREGUARD_PRIVATE_KEY=your_key_here
# ... other VPN settings

# System
PUID=1000  # Run 'id' to find yours
PGID=1000
TZ=America/New_York

# Media path
MEDIA_PATH=/mnt/truenas-media/media-stack
```

### 3. Set Up Storage

#### Option A: TrueNAS/NAS Storage (Recommended)

```bash
# Configure TrueNAS settings
export TRUENAS_HOST="truenas.local"
export TRUENAS_SHARE="/mnt/pool01/Media"

# Run mount script
./scripts/mount-truenas.sh
```

This creates the following structure:
```
/mnt/truenas-media/media-stack/
├── downloads/    # Completed downloads
├── incomplete/   # In-progress downloads
├── movies/       # Movie library
└── tv/           # TV show library
```

#### Option B: Local Storage

```bash
# Create directory structure
mkdir -p /path/to/media/{downloads,incomplete,movies,tv}

# Update .env
MEDIA_PATH=/path/to/media
```

### 4. Configure VPN

#### WireGuard (Recommended)

Get configuration from your VPN provider, then add to `.env`:

```bash
VPN_SERVICE_PROVIDER=custom
VPN_TYPE=wireguard
WIREGUARD_PRIVATE_KEY=<your_private_key>
WIREGUARD_PUBLIC_KEY=<your_public_key>
WIREGUARD_ADDRESSES=10.2.0.2/32
WIREGUARD_ENDPOINT_IP=<vpn_server_ip>
WIREGUARD_ENDPOINT_PORT=51820
VPN_DNS_ADDRESS=10.2.0.1
```

#### OpenVPN

For providers like NordVPN:

```bash
VPN_SERVICE_PROVIDER=nordvpn
VPN_TYPE=openvpn
OPENVPN_USER=your_username
OPENVPN_PASSWORD=your_password
SERVER_COUNTRIES=Switzerland
```

See [Gluetun Wiki](https://github.com/qdm12/gluetun-wiki) for provider-specific config.

### 5. Launch Stack

```bash
# Start all services
docker compose up -d

# Check status
docker compose ps

# View logs
docker compose logs -f
```

### 6. Configure DNS

Add DNS entries for your domain pointing to your server IP:

```
media-stack.home.example.com    → 192.168.1.100
*.media.home.example.com        → 192.168.1.100
```

Or configure in `/etc/hosts` for testing:
```
192.168.1.100  media-stack.home.example.com
192.168.1.100  emby.media.home.example.com
192.168.1.100  sonarr.media.home.example.com
192.168.1.100  radarr.media.home.example.com
```

## Initial Setup

### 1. Access Services

Navigate to `http://media-stack.${DOMAIN}` to see the Heimdall dashboard with links to all services.

### 2. Configure Prowlarr (Indexer Manager)

1. Access Prowlarr at `http://media-stack.${DOMAIN}:9696`
2. Add indexers:
   - **Torrent**: The Pirate Bay, 1337x, RARBG, etc.
   - **Usenet**: Add your NZBgeek/indexer with API key
3. Add applications:
   - Add Sonarr: `http://sonarr:8989` (use container hostname!)
   - Add Radarr: `http://radarr:7878`
   - Get API keys from Settings → General in each app
4. Sync indexers to apps

### 3. Configure Download Clients

#### In Sonarr (`http://sonarr.${DOMAIN}`):

1. Settings → Download Clients
2. Add qBittorrent:
   - Host: `localhost` (they share network via VPN container)
   - Port: `8080`
   - Category: `tv-sonarr`
3. Add SABnzbd:
   - Host: `localhost`
   - Port: `8081`
   - API Key: (from SABnzbd Settings → General)
   - Category: `tv`

4. Settings → Remote Path Mappings:
   - Add mapping for SABnzbd:
     - Host: `sabnzbd`
     - Remote Path: `/downloads/`
     - Local Path: `/media/downloads/`

#### In Radarr (`http://radarr.${DOMAIN}`):

1. Same as Sonarr, but use categories:
   - qBittorrent: `movies-radarr`
   - SABnzbd: `movies`

2. Add same remote path mapping for SABnzbd

### 4. Configure SABnzbd

1. Access SABnzbd at `http://media-stack.${DOMAIN}:8081`
2. Add Usenet provider:
   - Settings → Servers
   - Add server with credentials (Newshosting, Eweka, etc.)
   - Enable SSL: Port 563
   - Connections: 50
3. Settings → Folders:
   - Temporary Download Folder: `/incomplete-downloads`
   - Completed Download Folder: `/downloads`
4. Settings → Categories:
   - Add `tv` → `/downloads/tv/`
   - Add `movies` → `/downloads/movies/`
5. Settings → Special:
   - `host_whitelist`: Add `sabnzbd, localhost`
   - `inet_exposure`: Set to `1` (Local network)

### 5. Configure Media Libraries

#### In Emby (`http://emby.${DOMAIN}` or `http://<server-ip>:8096`):

1. Complete initial setup wizard
2. Add Libraries:
   - Movies: `/media/movies`
   - TV Shows: `/media/tv`
3. Configure metadata providers (TMDB, TVDB)

### 6. Set Quality Profiles

In both Sonarr and Radarr:

1. Settings → Profiles
2. Create/edit profiles to prefer WEB-DL over Bluray (to avoid huge files)
3. Settings → Quality → Set file size limits:
   - 1080p: Max 10 GB
   - 720p: Max 6 GB

### 7. Configure Seeding Limits (qBittorrent)

To avoid indefinite seeding:

1. Access qBittorrent web UI
2. Tools → Options → BitTorrent
3. Set limits:
   - Share ratio: 1.0
   - Seeding time: 2880 minutes (2 days)
   - Inactive seeding time: 2880 minutes
   - When ratio/time reached: **Pause**

## Configuration Details

### VPN Container

The VPN container uses Gluetun and provides network access to:
- qBittorrent (torrent client)
- SABnzbd (Usenet client)
- Prowlarr (indexer manager)

All services using `network_mode: "host"` in the stack share the VPN connection.

### Port Forwarding (Optional)

If your VPN supports port forwarding (like ProtonVPN):

```bash
# Use included script
./scripts/proton-port-forward.sh
```

### Docker Volumes

All service configurations are stored in Docker volumes:
- Persistent across container recreation
- Located in `/var/lib/docker/volumes/emby-media-stack_*`

To backup:
```bash
./scripts/backup-volumes.sh
```

## Troubleshooting

### Issue: Services Can't Connect

**Symptoms**: Sonarr/Radarr can't reach download clients

**Solution**: Use container hostnames, not IPs:
- ✅ `http://sonarr:8989`
- ❌ `http://172.20.0.5:8989`

For VPN-connected services (qBittorrent, SABnzbd, Prowlarr):
- Use `localhost` since they share the same network namespace

### Issue: SABnzbd Downloads Not Importing

**Symptoms**: Files download but don't move to media library

**Solution**: Add remote path mapping in Sonarr/Radarr:
- Host: `sabnzbd`
- Remote Path: `/downloads/`
- Local Path: `/media/downloads/`

### Issue: Massive File Downloads

**Symptoms**: 50-80 GB Bluray remuxes downloading

**Solution**:
1. Check quality profiles - disable Bluray qualities
2. Set file size limits in Settings → Quality
3. Clear queue of unwanted downloads

### Issue: Emby Won't Connect on Mobile

**Symptoms**: Can't access Emby from phone

**Solution**:
- Port 8096 is now exposed for direct access
- Use `http://<server-ip>:8096` in Emby mobile app
- For hostname access, ensure phone uses correct DNS server

### Issue: VPN Not Working

**Symptoms**: Real IP leaking, connection refused

**Check**:
```bash
# Check VPN container logs
docker logs vpn

# Test from qBittorrent container
docker exec qbittorrent curl ifconfig.me
```

Should show VPN IP, not your real IP.

### Issue: Slow SABnzbd Downloads

**Symptoms**: Downloads slower than expected

**Solutions**:
- Increase connections to 50 (Settings → Servers)
- Disable "Direct Unpack" if on slow disk
- Check disk I/O: `iostat -x 2` during downloads

## Advanced Configuration

### Custom Indexers

Add custom torrent/Usenet indexers in Prowlarr using Torznab/Newznab protocols.

### Custom Formats

Configure custom formats in Sonarr/Radarr for:
- Preferred release groups
- HDR/Dolby Vision preferences
- Audio format preferences (Atmos, DTS-HD)

### Notifications

Set up notifications in Sonarr/Radarr:
- Discord webhooks
- Email notifications
- Telegram bots

### SSL/HTTPS

For HTTPS with Let's Encrypt:
1. Use public domain
2. Configure Cloudflare DNS in `.env`
3. Update Traefik configuration for ACME

## Project Structure

```
emby-media-stack/
├── docker-compose.yml       # Main stack configuration
├── .env.example            # Environment variable template
├── .gitignore              # Git ignore rules
├── README.md               # This file
├── claude.md               # AI assistant notes
└── scripts/
    ├── mount-truenas.sh    # TrueNAS NFS mount helper
    ├── init-heimdall.sh    # Heimdall auto-config
    ├── backup-volumes.sh   # Backup Docker volumes
    ├── restore-volume.sh   # Restore Docker volumes
    └── proton-port-forward.sh  # ProtonVPN port forwarding
```

## Credits

Built with:
- [Emby](https://emby.media/) - Media server
- [Sonarr](https://sonarr.tv/) / [Radarr](https://radarr.video/) - PVR automation
- [Prowlarr](https://prowlarr.com/) - Indexer manager
- [qBittorrent](https://www.qbittorrent.org/) - Torrent client
- [SABnzbd](https://sabnzbd.org/) - Usenet client
- [Gluetun](https://github.com/qdm12/gluetun) - VPN client
- [Traefik](https://traefik.io/) - Reverse proxy
- [LinuxServer.io](https://www.linuxserver.io/) - Docker images

## License

MIT License - See LICENSE file for details

## Contributing

Contributions welcome! Please open an issue or PR for:
- Bug fixes
- Documentation improvements
- New features
- Configuration examples

---

**Note**: This stack is for personal use with content you own or have rights to access. Respect copyright laws in your jurisdiction.
