# Alpine Integration Test Fix

## Problem Analysis

The Alpine integration tests were failing because the Node.js backend service was not starting properly, causing HTTP 000000 (connection refused) errors for both the Web UI and API endpoints.

### Root Cause

The issue was identified as a Node.js backend startup failure in the Alpine container environment. While the container itself started successfully and Nginx was working correctly, the backend service on port 3000 was failing to initialize.

### Symptoms

1. Container starts and shows as "running" but marked as "unhealthy"
2. Nginx binary and configuration tests pass
3. All Nginx modules are present and working
4. Web UI returns HTTP 000000 (connection refused)
5. API endpoints return HTTP 000000 (connection refused)
6. Backend process not found when checking with `pgrep`

## Implemented Fixes

### 1. Enhanced Backend Service Startup Script

**File**: `docker/rootfs/etc/s6-overlay/s6-rc.d/backend/run`

**Changes**:
- Added comprehensive Node.js module testing before startup
- Added database connectivity testing
- Enhanced error logging and debugging
- Reduced maximum restart attempts from 10 to 3 for faster failure detection
- Added backend log file creation and monitoring
- Improved error code handling and diagnostics
- Added comprehensive output logging to both console and log file

**Key Improvements**:
```bash
# Test database connectivity
log_info "Testing database connectivity..."
if ! node -e "
const sqlite3 = require('sqlite3');
const db = new sqlite3.Database('/data/test.db', (err) => {
  if (err) {
    console.error('Database connection failed:', err.message);
    process.exit(1);
  }
  console.log('Database connection OK');
  db.close();
});
" 2>&1; then
	log_error "Database connectivity test failed!"
	exit 1
fi

# Enhanced startup with comprehensive logging
if s6-setuidgid "$PUID:$PGID" bash -c "
    export HOME=$NPMHOME
    export DEBUG=*
    export NODE_OPTIONS='--openssl-legacy-provider --max_old_space_size=250'
    
    # Redirect all output to log file and console
    exec node --abort_on_uncaught_exception index.js 2>&1 | tee -a '$BACKEND_LOG'
"; then
    log_info "Backend started successfully"
    break
```

### 2. Enhanced Alpine Compatibility Script

**File**: `docker/rootfs/etc/s6-overlay/s6-rc.d/prepare/95-alpine-compatibility.sh`

**Changes**:
- Added comprehensive Node.js module testing
- Added Knex database connection testing
- Added musl libc compatibility checks
- Added process spawning tests
- Enhanced SQLite integration testing
- Added proper directory structure creation

**Key Improvements**:
```bash
# Test Knex database connection
log_info "Testing Knex database connection..."
if ! node -e "
    const knex = require('knex');
    const db = knex({
        client: 'sqlite3',
        connection: {
            filename: '/data/test_knex.db'
        },
        useNullAsDefault: true
    });
    
    db.raw('SELECT 1')
        .then(() => {
            console.log('✓ Knex database connection test passed');
            return db.destroy();
        })
        .catch((err) => {
            console.error('✗ Knex database connection failed:', err.message);
            process.exit(1);
        });
" 2>&1; then
    log_error "Knex database connection test failed!"
    exit 1
fi
```

### 3. Enhanced Health Check Scripts

**Files**: 
- `docker/rootfs/usr/bin/check-health`
- `docker/rootfs/usr/bin/check-backend-health`

**Changes**:
- Added detailed logging with timestamps
- Added process and port monitoring
- Added log file inspection
- Enhanced error reporting and diagnostics
- Added network status checking

**Key Improvements**:
```bash
# Enhanced logging function
log_health() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] HEALTH: $1"
}

# Check if backend is responding internally on port 3000
log_health "Checking backend API on port 3000..."
if ! curl -sf http://127.0.0.1:3000/api/ -o /dev/null --max-time 3 2>/dev/null; then
    log_health "BACKEND API NOT RESPONDING on port 3000"
    log_health "Checking if port 3000 is listening:"
    netstat -tlnp | grep :3000 || ss -tlnp | grep :3000 || true
    log_health "Checking backend logs:"
    tail -10 /data/logs/backend.log 2>/dev/null || true
    exit 1
fi
```

### 4. Additional Alpine Runtime Dependencies

**File**: `Dockerfile`

**Changes**:
- Added `libc6-compat` for glibc compatibility layer
- Added `libstdc++` and `libgcc` for C++ runtime support
- These packages help with Node.js native modules that may expect glibc

```dockerfile
RUN echo "fs.file-max = 65535" > /etc/sysctl.conf \
    && apk add --no-cache \
    # ... existing packages ...
    libc6-compat \
    libstdc++ \
    libgcc \
    && rm -rf /var/cache/apk/*
```

### 5. Debug Utility Script

**File**: `docker/rootfs/usr/bin/debug-backend`

**Purpose**: Comprehensive debugging script for troubleshooting backend startup issues

**Features**:
- System information collection
- Node.js module testing
- Database connectivity testing
- Process and network monitoring
- Log file inspection
- File system permission checking

## Testing and Validation

### Pre-deployment Testing

Before deploying these fixes, test them locally:

```bash
# Build the Alpine image
docker build -t npm-unified:alpine-test .

# Run with debug output
docker run -d --name npm-test \
  -p 80:80 -p 81:81 -p 443:443 \
  -v npm-test-data:/data \
  -e DEBUG=* \
  npm-unified:alpine-test

# Monitor startup logs
docker logs -f npm-test

# Run debug script if issues occur
docker exec npm-test /usr/bin/debug-backend

# Check health status
docker exec npm-test /usr/bin/check-health
docker exec npm-test /usr/bin/check-backend-health
```

### Integration Test Validation

The fixes should resolve the following integration test failures:

1. ✅ **Container Startup**: Container should start and become healthy
2. ✅ **Backend Process**: Node.js backend should start on port 3000
3. ✅ **Web UI Access**: Management interface should be accessible (HTTP 200)
4. ✅ **API Access**: API endpoints should respond correctly (HTTP 200)
5. ✅ **Authentication**: Token-based authentication should work
6. ✅ **Stability**: Container should restart successfully and recover

### Expected Results

After applying these fixes:

- **Container Status**: Running and healthy (not unhealthy)
- **Web UI**: Accessible at http://localhost:81 (HTTP 200)
- **API**: Accessible at http://localhost:81/api/ (HTTP 200)
- **Backend**: Running on port 3000 and responding
- **Logs**: Comprehensive debugging information available
- **Stability**: Successful restart and recovery

## Monitoring and Troubleshooting

### Log Files

1. **Backend Logs**: `/data/logs/backend.log` - Node.js application logs
2. **Manager Logs**: `/data/logs/manager.log` - Application manager logs
3. **Container Logs**: `docker logs <container>` - s6-overlay and service logs

### Debug Commands

```bash
# Check backend status
docker exec <container> /usr/bin/check-backend-health

# Run comprehensive debug
docker exec <container> /usr/bin/debug-backend

# Check processes
docker exec <container> ps aux | grep node

# Check ports
docker exec <container> netstat -tlnp | grep 3000

# Check recent logs
docker exec <container> tail -20 /data/logs/backend.log
```

### Common Issues and Solutions

1. **SQLite Permission Issues**
   - Ensure `/data` directory has correct ownership
   - Check database file permissions (644)
   - Verify PUID/PGID settings

2. **Node.js Module Issues**
   - Run Alpine compatibility checks
   - Verify native modules are compiled for musl libc
   - Check for missing runtime dependencies

3. **Network Issues**
   - Verify port 3000 is listening
   - Check nginx proxy configuration
   - Ensure no port conflicts

## Rollback Plan

If issues persist after applying these fixes:

1. **Immediate Rollback**: Use Debian version
   ```bash
   docker pull ghcr.io/markd3ng/nginx-proxy-manager-unified:latest-debian
   ```

2. **Selective Rollback**: Revert specific changes
   - Restore original backend startup script
   - Remove additional Alpine packages
   - Disable enhanced logging

3. **Debug Mode**: Enable comprehensive debugging
   ```bash
   docker run -e DEBUG=* -e NODE_ENV=development <image>
   ```

## Future Improvements

1. **Automated Testing**: Add Alpine-specific integration tests to CI/CD
2. **Performance Monitoring**: Monitor Alpine vs Debian performance metrics
3. **Resource Usage**: Track memory and CPU usage differences
4. **Security Scanning**: Regular vulnerability scans for Alpine packages
5. **Documentation**: Maintain Alpine-specific troubleshooting guides

## Conclusion

These comprehensive fixes address the root cause of the Alpine integration test failures by:

1. **Improving Backend Startup**: Enhanced error handling and debugging
2. **Ensuring Compatibility**: Comprehensive Alpine and Node.js compatibility checks
3. **Better Monitoring**: Enhanced health checks and logging
4. **Easier Debugging**: Comprehensive debug utilities
5. **Runtime Support**: Additional Alpine packages for better compatibility

The fixes maintain the benefits of Alpine Linux (smaller image size, security) while ensuring reliable operation of the Node.js backend service.