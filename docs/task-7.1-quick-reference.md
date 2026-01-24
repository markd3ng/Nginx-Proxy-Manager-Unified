# Task 7.1: Performance Testing - Quick Reference

## One-Liners

### Basic Test
```powershell
.\scripts\run-performance-tests.ps1
```

### Extended Test
```powershell
.\scripts\run-performance-tests.ps1 -Duration 60 -Connections 200
```

### Skip Debian
```powershell
.\scripts\run-performance-tests.ps1 -SkipDebian
```

## Prerequisites

```powershell
# Check Docker
docker --version

# Build images
docker build -f Dockerfile.debian-backup -t npm-unified:debian .
docker build -t npm-unified:alpine .

# Install wrk (optional, recommended)
# Windows: Download from https://github.com/wg/wrk/releases
# Linux: sudo apt-get install wrk
# macOS: brew install wrk
```

## Expected Output

### Success
```
✓ Performance target MET
  Throughput change: -2.01%
  Latency P95 change: 2.60%
  Both within acceptable range (< 10% degradation)
```

### Failure
```
✗ Performance target NOT MET
  - Throughput degradation: 12.50% (> 10%)
  - Latency increase: 15.30% (> 10%)
```

## Key Metrics

| Metric | Target | Good | Acceptable | Concerning |
|--------|--------|------|------------|------------|
| Throughput Change | < 10% degradation | -5% to +10% | -10% to -5% | < -10% |
| Latency P95 Change | < 10% increase | -10% to +5% | +5% to +10% | > +10% |
| Memory Usage | Lower for Alpine | -30% to -10% | -10% to 0% | > 0% |
| CPU Usage | Similar | -5% to +5% | -10% to +10% | > +10% |

## Troubleshooting

### Container Won't Start
```powershell
docker logs npm-perf-test-alpine
docker run -it --rm -p 8181:8181 npm-unified:alpine
```

### Port in Use
```powershell
docker ps
docker stop <container_id>
```

### Low Performance
```powershell
# Check resources
docker stats

# Longer test
.\scripts\run-performance-tests.ps1 -Duration 60
```

### No wrk/ab
```
⚠ No HTTP benchmarking tool found
Performance tests will use basic curl measurements
```
**Solution:** Install wrk or ab for better accuracy

## Quick Optimization

### Nginx
```nginx
worker_processes auto;
worker_connections 2048;
```

### Container
```powershell
docker run --cpus=2 --memory=2g npm-unified:alpine
```

### Node.js
```bash
NODE_OPTIONS="--max-old-space-size=1024"
```

## Exit Codes

- `0` - Success, target achieved
- `1` - Error, test failed
- `2` - Target not met, optimization needed

## Files

- **Script:** `scripts/run-performance-tests.ps1`
- **Report:** `docs/performance-comparison.md`
- **Guide:** `docs/task-7.1-performance-testing-guide.md`

## Next Steps

### If Pass
1. Mark Task 7.1 complete
2. Proceed to Task 8: Security Testing

### If Fail
1. Review report
2. Optimize
3. Rebuild
4. Re-test

---

**Quick Help:** `Get-Help .\scripts\run-performance-tests.ps1 -Full`
