# Image Tagging Strategy

## Overview

This document describes the image tagging strategy for Nginx Proxy Manager Unified after the Alpine Linux migration. The strategy supports both Alpine and Debian images for rollback capability.

## Image Registry

All images are published to GitHub Container Registry (GHCR):
- Registry: `ghcr.io`
- Repository: `markd3ng/nginx-proxy-manager-unified`

## Tag Structure

### Alpine Images (Default)

Alpine is now the default base image. The following tags are available:

#### Architecture-Specific Tags
- `{branch}-alpine-amd64` - Alpine amd64 architecture
- `{branch}-alpine-arm64` - Alpine arm64 architecture
- `latest-alpine-amd64` - Latest Alpine amd64 (main branch only)
- `latest-alpine-arm64` - Latest Alpine arm64 (main branch only)

#### Multi-Architecture Manifest Tags
- `{branch}-alpine` - Alpine multi-arch manifest (amd64 + arm64)
- `latest-alpine` - Latest Alpine multi-arch (main branch only)
- `v{version}-{build}-alpine` - Versioned Alpine release

#### Default Tags (Point to Alpine)
- `{branch}` - Default multi-arch manifest (Alpine)
- `latest` - Latest default multi-arch (Alpine, main branch only)
- `v{version}-{build}` - Versioned release (Alpine)

### Debian Images (Rollback)

Debian images are maintained for rollback purposes:

#### Architecture-Specific Tags
- `{branch}-debian-amd64` - Debian amd64 architecture
- `{branch}-debian-arm64` - Debian arm64 architecture
- `latest-debian-amd64` - Latest Debian amd64 (main branch only)
- `latest-debian-arm64` - Latest Debian arm64 (main branch only)

#### Multi-Architecture Manifest Tags
- `{branch}-debian` - Debian multi-arch manifest (amd64 + arm64)
- `latest-debian` - Latest Debian multi-arch (main branch only)
- `v{version}-{build}-debian` - Versioned Debian release

## Tag Examples

### Main Branch (Production)

**Alpine (Default):**
```
ghcr.io/markd3ng/nginx-proxy-manager-unified:latest
ghcr.io/markd3ng/nginx-proxy-manager-unified:latest-alpine
ghcr.io/markd3ng/nginx-proxy-manager-unified:main
ghcr.io/markd3ng/nginx-proxy-manager-unified:main-alpine
ghcr.io/markd3ng/nginx-proxy-manager-unified:v2.13.6-123
ghcr.io/markd3ng/nginx-proxy-manager-unified:v2.13.6-123-alpine
```

**Debian (Rollback):**
```
ghcr.io/markd3ng/nginx-proxy-manager-unified:latest-debian
ghcr.io/markd3ng/nginx-proxy-manager-unified:main-debian
ghcr.io/markd3ng/nginx-proxy-manager-unified:v2.13.6-123-debian
```

### Develop Branch

**Alpine (Default):**
```
ghcr.io/markd3ng/nginx-proxy-manager-unified:develop
ghcr.io/markd3ng/nginx-proxy-manager-unified:develop-alpine
```

**Debian (Rollback):**
```
ghcr.io/markd3ng/nginx-proxy-manager-unified:develop-debian
```

## Usage Examples

### Pull Latest Alpine Image (Recommended)
```bash
docker pull ghcr.io/markd3ng/nginx-proxy-manager-unified:latest
```

### Pull Specific Alpine Version
```bash
docker pull ghcr.io/markd3ng/nginx-proxy-manager-unified:v2.13.6-123-alpine
```

### Pull Latest Debian Image (Rollback)
```bash
docker pull ghcr.io/markd3ng/nginx-proxy-manager-unified:latest-debian
```

### Pull Specific Architecture
```bash
# Alpine amd64
docker pull ghcr.io/markd3ng/nginx-proxy-manager-unified:latest-alpine-amd64

# Debian arm64
docker pull ghcr.io/markd3ng/nginx-proxy-manager-unified:latest-debian-arm64
```

## Docker Compose Examples

### Using Alpine (Default)
```yaml
version: '3.8'
services:
  npm:
    image: ghcr.io/markd3ng/nginx-proxy-manager-unified:latest
    # or
    # image: ghcr.io/markd3ng/nginx-proxy-manager-unified:latest-alpine
    ports:
      - "80:80"
      - "81:81"
      - "443:443"
    volumes:
      - ./data:/data
      - ./letsencrypt:/etc/letsencrypt
```

### Using Debian (Rollback)
```yaml
version: '3.8'
services:
  npm:
    image: ghcr.io/markd3ng/nginx-proxy-manager-unified:latest-debian
    ports:
      - "80:80"
      - "81:81"
      - "443:443"
    volumes:
      - ./data:/data
      - ./letsencrypt:/etc/letsencrypt
```

### Pinning to Specific Version
```yaml
version: '3.8'
services:
  npm:
    image: ghcr.io/markd3ng/nginx-proxy-manager-unified:v2.13.6-123-alpine
    ports:
      - "80:80"
      - "81:81"
      - "443:443"
    volumes:
      - ./data:/data
      - ./letsencrypt:/etc/letsencrypt
```

## Rollback Procedure

If issues are discovered with Alpine images, you can quickly rollback to Debian:

### Step 1: Stop Current Container
```bash
docker-compose down
```

### Step 2: Update docker-compose.yml
Change the image tag from Alpine to Debian:
```yaml
# Before (Alpine)
image: ghcr.io/markd3ng/nginx-proxy-manager-unified:latest

# After (Debian)
image: ghcr.io/markd3ng/nginx-proxy-manager-unified:latest-debian
```

### Step 3: Pull Debian Image and Restart
```bash
docker-compose pull
docker-compose up -d
```

### Step 4: Verify
```bash
docker-compose logs -f
```

## Tag Lifecycle

### Build Process
1. **Resolve Versions** - Determine Nginx and app versions
2. **Build Alpine** - Build Alpine images for amd64 and arm64
3. **Build Debian** - Build Debian images for amd64 and arm64 (rollback)
4. **Create Manifests** - Create multi-arch manifests for both Alpine and Debian
5. **Test** - Run integration tests on both Alpine and Debian images
6. **Push** - Push all tags to GHCR

### Tag Updates
- **Branch tags** (`main`, `develop`) - Updated on every push to the branch
- **Latest tags** (`latest`, `latest-alpine`, `latest-debian`) - Updated only on main branch
- **Version tags** (`v{version}-{build}`) - Created for each build, immutable

## Migration Timeline

### Phase 1: Parallel Deployment (Current)
- Both Alpine and Debian images are built and tested
- Alpine is the default (`latest` tag)
- Debian is available for rollback (`latest-debian` tag)

### Phase 2: Alpine Stabilization (After 30 days)
- Continue building both images
- Monitor Alpine adoption and stability
- Collect feedback from users

### Phase 3: Debian Deprecation (After 90 days)
- If Alpine is stable, announce Debian deprecation
- Continue building Debian for 6 months
- Update documentation to recommend Alpine

### Phase 4: Debian Removal (After 6 months)
- Stop building Debian images
- Remove Debian-related CI/CD jobs
- Keep Dockerfile.debian-backup for reference

## Best Practices

### For Users
1. **Use explicit tags** - Avoid using `latest` in production, pin to specific versions
2. **Test before upgrading** - Test new versions in staging before production
3. **Monitor logs** - Watch container logs after upgrades
4. **Have rollback plan** - Know how to quickly switch to Debian if needed

### For Developers
1. **Test both images** - Ensure changes work on both Alpine and Debian
2. **Update documentation** - Keep tagging documentation up to date
3. **Monitor CI/CD** - Watch for build failures or test regressions
4. **Communicate changes** - Announce breaking changes in release notes

## Troubleshooting

### Image Not Found
```bash
# Check available tags
docker search ghcr.io/markd3ng/nginx-proxy-manager-unified

# Or use GitHub Container Registry UI
# https://github.com/markd3ng/nginx-proxy-manager-unified/pkgs/container/nginx-proxy-manager-unified
```

### Wrong Architecture
```bash
# Check image architecture
docker inspect ghcr.io/markd3ng/nginx-proxy-manager-unified:latest | grep Architecture

# Pull specific architecture
docker pull --platform linux/amd64 ghcr.io/markd3ng/nginx-proxy-manager-unified:latest
```

### Rollback Issues
If rollback to Debian fails:
1. Check Debian image availability: `docker pull ghcr.io/markd3ng/nginx-proxy-manager-unified:latest-debian`
2. Verify volumes are compatible (they should be)
3. Check logs: `docker logs <container_name>`
4. Report issues on GitHub

## References

- [Docker Multi-Platform Images](https://docs.docker.com/build/building/multi-platform/)
- [GitHub Container Registry](https://docs.github.com/en/packages/working-with-a-github-packages-registry/working-with-the-container-registry)
- [Docker Tagging Best Practices](https://docs.docker.com/develop/dev-best-practices/)
- [Alpine Migration Design Document](./alpine-migration-strategy-decision.md)
