# Task 6: Image Size Measurement - Quick Reference

## Quick Start

```powershell
# 1. Build both images (if not already built)
docker build -f Dockerfile.debian-backup -t npm-unified:debian .
docker build -t npm-unified:alpine .

# 2. Measure and compare
.\scripts\measure-image-size.ps1

# 3. Check result
if ($LASTEXITCODE -eq 0) { "✓ Target achieved" } else { "✗ Target not met" }

# 4. If target not met, analyze
.\scripts\analyze-image-layers.ps1 -ImageTag "npm-unified:alpine"
```

## One-Liner Commands

```powershell
# Quick size check
docker images npm-unified --format "{{.Tag}}: {{.Size}}"

# Detailed comparison
docker images npm-unified:debian npm-unified:alpine --format "table {{.Repository}}\t{{.Tag}}\t{{.Size}}"

# Layer analysis
docker history npm-unified:alpine --human | Select-Object -First 20
```

## Expected Results

| Metric | Target |
|--------|--------|
| Size Reduction | >= 100 MB |
| Percentage Reduction | ~20-30% |
| Alpine Image Size | < Debian - 100MB |

## Success Checklist

- [ ] Debian image built and measured
- [ ] Alpine image built and measured
- [ ] Size difference calculated
- [ ] Target (>= 100MB) achieved
- [ ] Report generated
- [ ] Requirements validated

## If Target Not Met

```powershell
# 1. Analyze layers
.\scripts\analyze-image-layers.ps1 -ImageTag "npm-unified:alpine"

# 2. Check for bloat
docker run --rm npm-unified:alpine du -sh /* 2>/dev/null | sort -h

# 3. Find large files
docker run --rm npm-unified:alpine find / -type f -size +10M 2>/dev/null

# 4. Review packages
docker run --rm npm-unified:alpine apk list --installed
```

## Common Optimizations

```dockerfile
# Clean apk cache
RUN apk add --no-cache package && rm -rf /var/cache/apk/*

# Clean Python cache
RUN find /opt/certbot -name __pycache__ -exec rm -rf {} +

# Combine commands
RUN apk add pkg1 pkg2 && command1 && command2 && cleanup
```

## Files Generated

- `docs/image-size-comparison.md` - Detailed report
- Exit code 0 = Success, 2 = Target not met

## Requirements Validated

- ✓ 11.1: Measure Alpine image size
- ✓ 11.2: Compare with Debian
- ✓ 11.3: Verify >= 100MB reduction
- ✓ 11.4: Report size reduction
- ✓ 11.5: Identify optimizations

---

**Next:** Task 7 (Performance Testing) or optimize if target not met
