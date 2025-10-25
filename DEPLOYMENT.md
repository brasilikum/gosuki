# GoSuki Deployment Guide for fly.io

This guide explains how to deploy GoSuki to fly.io cloud platform.

## Prerequisites

1. **fly.io Account**: Sign up at [fly.io](https://fly.io)
2. **flyctl CLI**: Install the fly.io command-line tool
   ```bash
   curl -L https://fly.io/install.sh | sh
   ```
3. **Authentication**: Log in to fly.io
   ```bash
   flyctl auth login
   ```

## Important Considerations

### What Works in Cloud Deployment
- ✅ Web UI for bookmark management
- ✅ SQLite database with persistent storage
- ✅ Import/export functionality
- ✅ Tag management and search
- ✅ Buku compatibility

### What Doesn't Work
- ❌ Real-time browser bookmark monitoring (requires local file system access)
- ❌ Multi-browser sync features
- ❌ Automatic browser detection

**Note**: The cloud deployment provides a centralized web-based bookmark manager, but the real-time browser monitoring features require running GoSuki locally on your machine.

## Deployment Steps

### 1. Customize Configuration

Edit `fly.toml` to customize your deployment:

```toml
app = 'gosuki'  # Change this to your preferred app name
primary_region = 'iad'  # Change to your preferred region
```

Available regions: Run `flyctl platform regions` to see all options.

### 2. Create the Fly.io Application

```bash
flyctl apps create gosuki
# Or use the name from your fly.toml
```

### 3. Create Persistent Volume

The SQLite database requires persistent storage:

```bash
flyctl volumes create gosuki_data \
  --region iad \
  --size 1
```

**Note**: Change the region to match your `primary_region` in `fly.toml`.

### 4. Deploy the Application

```bash
flyctl deploy
```

This will:
- Build the Docker image
- Push it to fly.io registry
- Create machines with the volume attached
- Start the application

### 5. Verify Deployment

Check the deployment status:

```bash
flyctl status
```

View logs:

```bash
flyctl logs
```

### 6. Access Your Application

```bash
flyctl open
```

Or visit: `https://your-app-name.fly.dev`

## Configuration

### Environment Variables

You can add environment variables in `fly.toml`:

```toml
[env]
  GOSUKI_DATA_DIR = "/data"
  # Add other environment variables here
```

### Scaling

Adjust resources in `fly.toml`:

```toml
[[vm]]
  memory = '1gb'  # Increase if needed
  cpu_kind = 'shared'
  cpus = 1        # Increase for better performance
```

Apply changes:

```bash
flyctl deploy
```

### Auto-scaling

The current configuration uses auto-stop/auto-start:

- `auto_stop_machines = 'stop'` - Stops machines when idle
- `auto_start_machines = true` - Starts machines on request
- `min_machines_running = 0` - No machines running when idle (saves costs)

For always-on service, change to:

```toml
[http_service]
  auto_stop_machines = 'off'
  min_machines_running = 1
```

## Database Management

### Backup Database

```bash
# SSH into the machine
flyctl ssh console

# Inside the machine, copy the database
cat /data/gosuki.db > /tmp/backup.db

# From your local machine
flyctl ssh sftp get /tmp/backup.db ./gosuki-backup.db
```

### Restore Database

```bash
# Copy local database to fly.io
flyctl ssh sftp shell

# Inside sftp
put gosuki-backup.db /data/gosuki.db
```

## Importing Bookmarks

### From Buku

1. Access the application via SSH:
   ```bash
   flyctl ssh console
   ```

2. Import bookmarks:
   ```bash
   /app/gosuki import buku
   ```

### From Pocket

1. Export your bookmarks from Pocket as CSV

2. Copy the file to fly.io:
   ```bash
   flyctl ssh sftp shell
   put pocket-export.csv /tmp/pocket-export.csv
   ```

3. Import via SSH:
   ```bash
   flyctl ssh console
   /app/gosuki import pocket /tmp/pocket-export.csv
   ```

## Monitoring

### View Logs

```bash
# Real-time logs
flyctl logs

# Last 200 lines
flyctl logs --lines 200
```

### Check Health

```bash
flyctl status
flyctl checks list
```

## Updating

To deploy new version:

```bash
git pull
flyctl deploy
```

## Troubleshooting

### Application Won't Start

1. Check logs:
   ```bash
   flyctl logs
   ```

2. Verify volume is mounted:
   ```bash
   flyctl ssh console
   ls -la /data
   ```

### Out of Memory

Increase memory in `fly.toml`:

```toml
[[vm]]
  memory = '2gb'
```

Then redeploy:

```bash
flyctl deploy
```

### Database Issues

1. Check database permissions:
   ```bash
   flyctl ssh console
   ls -la /data
   ```

2. Verify database integrity:
   ```bash
   flyctl ssh console
   sqlite3 /data/gosuki.db "PRAGMA integrity_check;"
   ```

## Cost Considerations

- **Compute**: Billed per second while machines are running
- **Storage**: Volume storage is billed at ~$0.15/GB/month
- **Bandwidth**: Free tier includes 100GB/month

With `auto_stop_machines` enabled, costs are minimal when the app is not in use.

## Security

### HTTPS

fly.io automatically provides HTTPS with valid certificates.

### Authentication

GoSuki doesn't include built-in authentication. Consider:

1. Using fly.io private networking
2. Adding authentication proxy
3. Running locally for sensitive bookmarks

## Advanced Configuration

### Custom Domain

```bash
flyctl certs create yourdomain.com
```

Update DNS:
```
CNAME @ your-app-name.fly.dev
```

### Multiple Regions

Deploy to multiple regions for better latency:

```bash
flyctl scale count 2 --region iad,lhr
```

### Secrets

For sensitive configuration:

```bash
flyctl secrets set API_KEY=your-secret-key
```

## Support

- GoSuki Issues: https://github.com/blob42/gosuki/issues
- fly.io Docs: https://fly.io/docs
- fly.io Community: https://community.fly.io

## Local Development with Docker

Test the Docker build locally:

```bash
# Build
docker build -t gosuki .

# Run
docker run -p 2025:2025 -v gosuki-data:/data gosuki

# Access at http://localhost:2025
```
