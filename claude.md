# Claude Code Assistant Notes

This document contains notes from building and troubleshooting this media stack with Claude Code AI assistant. It provides insights into common issues, lessons learned, and best practices discovered during development.

## Project History

This stack was built iteratively over multiple sessions, evolving from a basic torrent-only setup to a full-featured media automation platform with both torrent and Usenet support.

### Key Milestones

1. **Initial Setup**: Basic Docker Compose stack with Emby, Sonarr, Radarr, qBittorrent
2. **VPN Integration**: Added Gluetun VPN container for download client protection
3. **Usenet Addition**: Integrated SABnzbd and Usenet indexers via Prowlarr
4. **Quality Control**: Implemented file size limits and quality profiles to prevent massive downloads
5. **Optimization**: Performance tuning for SABnzbd and download management

## Critical Lessons Learned

### 1. Container Networking: Use Hostnames, Not IPs

**Problem**: Services frequently lost connection to each other when using IP addresses.

**Root Cause**: Docker container IPs change on restart, breaking configured connections.

**Solution**: Always use container hostnames in Docker Compose networks:
```yaml
# ✅ CORRECT
http://sonarr:8989

# ❌ WRONG
http://172.20.0.5:8989
```

**Exception**: Services using `network_mode: "host"` (sharing VPN container network) should use `localhost`.

### 2. Remote Path Mappings for SABnzbd

**Problem**: SABnzbd downloads completed but Sonarr/Radarr couldn't import files.

**Root Cause**: Path mismatch between SABnzbd's view (`/downloads/`) and Sonarr/Radarr's view when accessed through container hostnames.

**Solution**: Add remote path mapping in Sonarr/Radarr:
- Host: `sabnzbd`
- Remote Path: `/downloads/`
- Local Path: `/media/downloads/`

**Why This Works**: When Sonarr sees SABnzbd report `/downloads/file.mkv`, it translates it to `/media/downloads/file.mkv` which matches Sonarr's mounted volume.

### 3. Quality Profiles Can Cost You

**Problem**: Accidentally triggered an upgrade search that queued 247 GB of Bluray remuxes.

**Root Cause**: Quality profile had Bluray-720p and Bluray-1080p enabled with no file size limits.

**Solution**:
1. Disable Bluray qualities if you don't want large files
2. Set file size limits in Quality Definitions
3. Use WEB-DL as preferred quality (smaller, faster)

**Implementation**:
```sql
-- Set max file sizes in Radarr/Sonarr database
UPDATE QualityDefinitions SET MaxSize = 10 WHERE Quality IN (3, 4, 5, 9, 14, 15);  -- 1080p
UPDATE QualityDefinitions SET MaxSize = 6 WHERE Quality IN (8, 12);  -- 720p
```

### 4. SABnzbd Direct Unpack on Slow Disks

**Problem**: Download speeds dropped from 20 MB/s to 2.4 MB/s after enabling Direct Unpack.

**Root Cause**: System overwhelmed with 64.7% I/O wait - HDD couldn't handle simultaneous downloading and unpacking.

**Solution**: Disable Direct Unpack on slow storage:
```ini
direct_unpack = 0
```

**Lesson**: Direct Unpack is great for SSDs but can bottleneck HDDs or NFS mounts.

### 5. qBittorrent Seeding Management

**Problem**: Sonarr warned about qBittorrent removing torrents before import could complete.

**Root Cause**: qBittorrent's `ShareLimitAction` was set to "Remove", deleting torrents immediately after seeding limits were reached.

**Solution**: Set action to "Pause" instead:
```ini
Session\ShareLimitAction=Pause
Session\GlobalMaxRatio=1
Session\GlobalMaxSeedingMinutes=2880
```

**Why**: Pausing keeps the torrent available for Sonarr to import, then can be manually removed later.

### 6. Language Preferences

**Problem**: Sonarr downloading Spanish dubbed episodes instead of English.

**Root Cause**: No language profile configured, so Sonarr grabbed whatever was available first.

**Solution**: Configure language profiles:
- Settings → Profiles → Languages → Set to English
- Check release profiles to exclude unwanted languages

### 7. Emby Mobile Access

**Problem**: Emby mobile app couldn't connect to server.

**Root Cause**: Port 8096 wasn't exposed to host, only accessible through Traefik.

**Solution**: Expose both Traefik proxy and direct port access:
```yaml
emby:
  ports:
    - "8096:8096"  # Direct access for mobile apps
  labels:
    - "traefik.enable=true"  # Also available via Traefik
```

**Why**: Mobile apps often need direct port access and don't work well with reverse proxies.

### 8. SABnzbd API Security

**Problem**: Sonarr/Radarr getting 403 Forbidden when connecting to SABnzbd.

**Root Cause**: SABnzbd's security settings blocking container network access.

**Solution**: Update `sabnzbd.ini`:
```ini
inet_exposure = 1
host_whitelist = sabnzbd, localhost
```

**Security Note**: This allows access from Docker network. For internet-facing setups, use more restrictive settings and API key authentication.

## Database Direct Manipulation

Several issues required direct SQLite database manipulation:

### Radarr Quality Profile Fix

When quality profile became corrupted with double-escaped JSON:

```python
import sqlite3
import json

profile_items = [
    {"quality": 6, "items": [], "allowed": False},  # Bluray-720p
    {"quality": 7, "items": [], "allowed": False},  # Bluray-1080p
    # ... other qualities
]

conn = sqlite3.connect('/var/lib/docker/volumes/emby-media-stack_radarr-config/_data/radarr.db')
cursor = conn.cursor()
cursor.execute("UPDATE QualityProfiles SET Items = ? WHERE Id = 6", (json.dumps(profile_items),))
conn.commit()
conn.close()
```

### Sonarr Path Mapping Fix

```sql
INSERT INTO RemotePathMappings (Host, RemotePath, LocalPath)
VALUES ('sabnzbd', '/downloads/', '/media/downloads/');
```

### File Renaming Configuration

```sql
UPDATE NamingConfig SET RenameEpisodes = 1;
UPDATE NamingConfig SET StandardEpisodeFormat = '{Series Title} - S{season:00}E{episode:00} - {Episode Title}';
```

**Warning**: Always backup databases before direct manipulation:
```bash
docker exec sonarr cp /config/sonarr.db /config/sonarr.db.backup
```

## Performance Optimization

### SABnzbd Tuning

Optimal configuration for 20 MB/s downloads on HDD storage:

```ini
[servers]
connections = 50
ssl = 1

[misc]
direct_unpack = 0
pre_check = 1
```

### qBittorrent Queue Management

To prevent "queued" state issues:

- Tools → Options → Downloads
  - Max active downloads: 50
  - Max active uploads: 50
  - Max active torrents: 100

### Radarr Bulk Import Management

When importing large libraries:

1. Expect "RefreshMovie" commands to run for each movie
2. This is normal - downloads metadata from TMDB
3. Don't panic if UI is slow during bulk imports
4. If UI becomes unresponsive, restart: `docker restart radarr`

## Docker Compose Best Practices

### Volume Mounts

Use consistent paths across all containers:

```yaml
volumes:
  - ${MEDIA_PATH}:/media  # All *arr apps

# qBittorrent and SABnzbd
volumes:
  - ${MEDIA_PATH}/downloads:/downloads
  - ${MEDIA_PATH}/incomplete:/incomplete-downloads
```

### Environment Variable Usage

Parameterize everything that might change:

```yaml
environment:
  - PUID=${PUID:-1000}
  - PGID=${PGID:-1000}
  - TZ=${TZ:-UTC}
```

### Network Modes

- **Traefik/Sonarr/Radarr/Emby**: Use bridge network for Traefik routing
- **qBittorrent/SABnzbd/Prowlarr**: Use `network_mode: "host"` to share VPN container network

## Troubleshooting Commands

### Check Container Networking

```bash
# Verify container can reach another
docker exec sonarr wget -qO- http://sabnzbd:8081

# Check DNS resolution
docker exec sonarr nslookup sabnzbd

# Test VPN
docker exec qbittorrent curl ifconfig.me
```

### Database Queries

```bash
# Check Sonarr remote path mappings
docker exec sonarr sqlite3 /config/sonarr.db "SELECT * FROM RemotePathMappings;"

# Check Radarr quality profile
docker exec radarr sqlite3 /config/radarr.db "SELECT Id, Name, Items FROM QualityProfiles;"

# View Sonarr naming config
docker exec sonarr sqlite3 /config/sonarr.db "SELECT * FROM NamingConfig;"
```

### Log Analysis

```bash
# Follow all logs
docker compose logs -f

# Specific service
docker compose logs -f sonarr

# Search for errors
docker compose logs | grep -i error

# Last 100 lines
docker compose logs --tail 100 sonarr
```

### Disk I/O Monitoring

```bash
# Monitor I/O wait during downloads
iostat -x 2

# Check disk usage
df -h /mnt/truenas-media

# Check load average
uptime
```

## Configuration File Locations

All service configs are in Docker volumes:

```
/var/lib/docker/volumes/emby-media-stack_*/
├── sonarr-config/_data/sonarr.db
├── radarr-config/_data/radarr.db
├── prowlarr-config/_data/prowlarr.db
├── qbittorrent-config/_data/qBittorrent.conf
├── sabnzbd-config/_data/sabnzbd.ini
└── emby-config/_data/
```

Access directly or via container:
```bash
# Direct file edit
sudo nano /var/lib/docker/volumes/emby-media-stack_qbittorrent-config/_data/qBittorrent.conf

# Via container
docker exec qbittorrent cat /config/qBittorrent/qBittorrent.conf
```

## Common Gotchas

1. **Don't commit `.env` file** - Contains VPN credentials and API keys
2. **Backup before database edits** - SQLite corruption is hard to recover from
3. **Use containernames, not IPs** - IPs change, hostnames don't
4. **Check file permissions** - Media files need to be readable by PUID/PGID
5. **Monitor disk space** - Queue can fill disk fast with large downloads
6. **Test VPN before adding torrents** - Ensure IP leak protection works
7. **Configure remote path mappings** - Required for SABnzbd imports
8. **Set quality limits** - Prevent surprise 80 GB downloads
9. **Pause, don't remove** - Let Sonarr/Radarr import before torrent removal
10. **Enable renaming** - Clean filenames make media libraries more usable

## Future Improvements

Potential enhancements for this stack:

- **Bazarr**: Automated subtitle downloads
- **Requestrr**: Discord bot for media requests
- **Tautulli**: Emby monitoring and statistics
- **Organizr**: Unified authentication and tabbed interface
- **Notifiarr**: Unified notification system
- **Custom Scripts**: Automated quality upgrades, duplicate detection
- **Metrics**: Prometheus + Grafana for monitoring
- **Backup Automation**: Scheduled volume backups to S3/B2

## Resources

- [Servarr Wiki](https://wiki.servarr.com/) - Official Sonarr/Radarr documentation
- [TRaSH Guides](https://trash-guides.info/) - Quality profiles and custom formats
- [Gluetun Wiki](https://github.com/qdm12/gluetun-wiki) - VPN configuration
- [LinuxServer.io Docs](https://docs.linuxserver.io/) - Docker image documentation

## Contact

For questions or issues with this specific setup, please open an issue on the GitHub repository.

---

*These notes were generated during iterative development with Claude Code AI assistant. They represent real troubleshooting sessions and working solutions.*
