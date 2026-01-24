# Task 4.2: Functionality Verification Guide

## Overview

This document provides instructions for verifying the basic functionality of the Alpine-based Docker image. This includes starting the container, verifying Nginx starts correctly, and testing the health check endpoint.

## Prerequisites

- Docker installed and running
- Alpine image built successfully (Task 4.1 complete)
- Image tag: `npm-unified:alpine-test`
- Ports 80, 81, and 443 available

## Quick Start

### Automated Testing

Run the automated test script:

```powershell
# Windows PowerShell
cd nginx-proxy-manager-unified
.\scripts\test-basic-functionality.ps1
```

```bash
# Linux/macOS
cd nginx-proxy-manager-unified
chmod +x scripts/test-basic-functionality.sh
./scripts/test-basic-functionality.sh
```

### Manual Testing

If you prefer manual testing, follow the steps below.

## Manual Verification Steps

### Step 1: Start Container

```bash
docker run -d \
  --name npm-test \
  -p 81:81 \
  -p 80:80 \
  -p 443:443 \
  -e DISABLE_IPV6=true \
  npm-unified:alpine-test
```

**Expected Output:**
```
<container-id>
```

**Verification:**
```bash
docker ps | grep npm-test
```

Should show container in "Up" status.

### Step 2: Check Container Status

```bash
docker inspect -f '{{.State.Status}}' npm-test
```

**Expected Output:**
```
running
```

### Step 3: View Container Logs

```bash
docker logs npm-test
```

**Expected Output:**
Look for:
- ✅ s6-overlay initialization messages
- ✅ Nginx startup messages
- ✅ Backend service startup
- ❌ No `[error]` or `[emerg]` messages

**Sample Good Output:**
```
[s6-init] making user provided files available at /var/run/s6/etc...
[s6-init] ensuring user provided files have correct perms...
[fix-attrs.d] applying ownership & permissions fixes...
[fix-attrs.d] done.
[cont-init.d] executing container initialization scripts...
[cont-init.d] 01-setup: executing...
[cont-init.d] 01-setup: exited 0.
[cont-init.d] done.
[services.d] starting services
[services.d] done.
```

### Step 4: Verify Nginx Process

```bash
docker exec npm-test ps aux | grep nginx
```

**Expected Output:**
```
root       123  0.0  0.1  12345  6789 ?        Ss   12:00   0:00 nginx: master process
npm        124  0.0  0.1  12345  6789 ?        S    12:00   0:00 nginx: worker process
```

### Step 5: Test Nginx Configuration

```bash
docker exec npm-test nginx -t
```

**Expected Output:**
```
nginx: the configuration file /etc/nginx/nginx.conf syntax is ok
nginx: configuration file /etc/nginx/nginx.conf test is successful
```

### Step 6: Check Nginx Version

```bash
docker exec npm-test nginx -v
```

**Expected Output:**
```
nginx version: nginx/1.29.4
```

### Step 7: Verify Nginx Modules

```bash
docker exec npm-test nginx -V
```

**Expected Output:**
Should include modules like:
- `--with-http_ssl_module`
- `--with-http_v2_module`
- `--with-http_v3_module`
- `--with-http_realip_module`
- `--with-http_gzip_static_module`
- `--add-module=ngx_http_brotli_module`
- `--add-module=ngx_http_geoip2_module`

### Step 8: Test Health Check Endpoint

Wait 30-60 seconds for services to fully start, then:

```bash
curl http://localhost:81/api/health
```

**Expected Output:**
```json
{"status":"OK"}
```

Or:

```bash
curl -I http://localhost:81/api/health
```

**Expected Output:**
```
HTTP/1.1 200 OK
...
```

### Step 9: Verify Port Bindings

```bash
docker port npm-test
```

**Expected Output:**
```
80/tcp -> 0.0.0.0:80
81/tcp -> 0.0.0.0:81
443/tcp -> 0.0.0.0:443
```

### Step 10: Check Key Files

```bash
# Nginx binary
docker exec npm-test test -f /usr/sbin/nginx && echo "✓ Nginx binary exists"

# Certbot
docker exec npm-test test -f /opt/certbot/bin/certbot && echo "✓ Certbot exists"

# Application
docker exec npm-test test -f /app/index.js && echo "✓ Application exists"

# Nginx config
docker exec npm-test test -f /etc/nginx/nginx.conf && echo "✓ Nginx config exists"

# s6-overlay
docker exec npm-test test -f /init && echo "✓ s6-overlay exists"
```

**Expected Output:**
All checks should print "✓ ... exists"

### Step 11: Verify Alpine Linux

```bash
docker exec npm-test cat /etc/alpine-release
```

**Expected Output:**
```
3.19.x
```

### Step 12: Check Running Services

```bash
docker exec npm-test s6-svstat /var/run/s6/services/*
```

**Expected Output:**
All services should be "up" with uptime.

## Verification Checklist

- [ ] Container starts successfully
- [ ] Container status is "running"
- [ ] No critical errors in logs
- [ ] Nginx process is running
- [ ] Nginx configuration test passes
- [ ] Nginx version is correct (1.29.4)
- [ ] All required Nginx modules are present
- [ ] Health check endpoint responds (200 OK)
- [ ] All ports are bound correctly
- [ ] Key files exist in container
- [ ] Alpine Linux version is 3.19.x
- [ ] s6-overlay services are running

## Success Criteria

The image passes basic functionality verification if:

1. ✅ **Container Starts**: Container starts without errors
2. ✅ **Nginx Runs**: Nginx process is running and configuration is valid
3. ✅ **Health Check**: Health endpoint returns 200 OK within 60 seconds
4. ✅ **No Errors**: No critical errors in container logs
5. ✅ **Alpine Base**: Container is running Alpine Linux 3.19

## Common Issues and Solutions

### Issue 1: Container Exits Immediately

**Symptom:**
```bash
docker ps -a | grep npm-test
# Shows "Exited (1)" status
```

**Diagnosis:**
```bash
docker logs npm-test
```

**Common Causes:**
- Nginx configuration error
- Missing required files
- Permission issues
- Port already in use

**Solution:**
- Check logs for specific error
- Verify all files copied correctly
- Check port availability: `netstat -an | grep "81\|80\|443"`

### Issue 2: Health Check Fails

**Symptom:**
```bash
curl http://localhost:81/api/health
# Connection refused or timeout
```

**Diagnosis:**
```bash
docker logs npm-test
docker exec npm-test netstat -tlnp
```

**Common Causes:**
- Backend service not started
- Port not bound correctly
- Service still starting up

**Solution:**
- Wait longer (up to 2 minutes)
- Check if backend process is running: `docker exec npm-test ps aux | grep node`
- Check port binding: `docker port npm-test`

### Issue 3: Nginx Configuration Test Fails

**Symptom:**
```bash
docker exec npm-test nginx -t
# nginx: [emerg] ...
```

**Diagnosis:**
Check specific error message in output.

**Common Causes:**
- Missing configuration files
- Invalid syntax in nginx.conf
- Missing directories

**Solution:**
- Verify nginx.conf exists: `docker exec npm-test cat /etc/nginx/nginx.conf`
- Check required directories: `docker exec npm-test ls -la /data/nginx/`
- Review Dockerfile COPY commands

### Issue 4: Port Already in Use

**Symptom:**
```
Error starting userland proxy: listen tcp4 0.0.0.0:81: bind: address already in use
```

**Solution:**
```bash
# Find process using port
netstat -ano | findstr :81  # Windows
lsof -i :81                 # Linux/macOS

# Stop conflicting service or use different ports
docker run -d --name npm-test -p 8081:81 -p 8080:80 -p 8443:443 npm-unified:alpine-test
```

### Issue 5: Permission Denied Errors

**Symptom:**
```
[error] open() "/var/log/nginx/error.log" failed (13: Permission denied)
```

**Solution:**
- Verify npm user exists: `docker exec npm-test id npm`
- Check file permissions: `docker exec npm-test ls -la /var/log/nginx/`
- Review Dockerfile RUN commands for permission setup

## Advanced Verification

### Test Certbot

```bash
docker exec npm-test certbot --version
```

**Expected Output:**
```
certbot 2.x.x
```

### Test Node.js

```bash
docker exec npm-test node --version
```

**Expected Output:**
```
v25.x.x
```

### Test Python

```bash
docker exec npm-test python3 --version
```

**Expected Output:**
```
Python 3.11.x
```

### Check Installed Packages

```bash
docker exec npm-test apk list --installed | grep -E "nginx|openssl|curl"
```

### Inspect Image Layers

```bash
docker history npm-unified:alpine-test --no-trunc
```

### Check Image Size

```bash
docker images npm-unified:alpine-test
```

**Expected:** ~200-300 MB

## Interactive Testing

### Access Container Shell

```bash
docker exec -it npm-test /bin/bash
```

### Inside Container:

```bash
# Check Alpine version
cat /etc/alpine-release

# Check Nginx
nginx -t
nginx -V

# Check Certbot
certbot --version

# Check Node.js
node --version

# Check running processes
ps aux

# Check network
netstat -tlnp

# Check disk usage
df -h

# Check environment
env | grep NPM

# Exit
exit
```

## Cleanup

### Stop Container

```bash
docker stop npm-test
```

### Remove Container

```bash
docker rm npm-test
```

### Remove Image (if needed)

```bash
docker rmi npm-unified:alpine-test
```

## Next Steps

After successful verification:

1. **Mark Task 4.2 as complete**
2. **Document results** in task summary
3. **Proceed to Task 5:** Verify Core Functionality
   - Test Nginx modules
   - Test Certbot
   - Test s6-overlay
   - Run integration tests

## Performance Notes

### Startup Time

Expected startup time: 10-30 seconds
- s6-overlay initialization: 2-5 seconds
- Nginx startup: 1-2 seconds
- Backend service startup: 5-20 seconds

### Memory Usage

Check memory usage:
```bash
docker stats npm-test --no-stream
```

Expected: 100-200 MB RAM usage at idle

### CPU Usage

Expected: <5% CPU at idle

## Troubleshooting Commands

```bash
# Full logs
docker logs npm-test

# Follow logs
docker logs -f npm-test

# Last 50 lines
docker logs --tail 50 npm-test

# Logs since 5 minutes ago
docker logs --since 5m npm-test

# Container details
docker inspect npm-test

# Container stats
docker stats npm-test

# Process list
docker top npm-test

# File system changes
docker diff npm-test

# Export logs to file
docker logs npm-test > npm-test-logs.txt 2>&1
```

## References

- **Test Script:** `scripts/test-basic-functionality.ps1`
- **Dockerfile:** `nginx-proxy-manager-unified/Dockerfile`
- **Design Document:** `.kiro/specs/alpine-migration/design.md`
- **Requirements:** `.kiro/specs/alpine-migration/requirements.md`
- **Task 4.1 Guide:** `docs/task-4.1-build-verification-guide.md`
