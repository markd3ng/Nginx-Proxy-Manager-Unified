# Task 4: Quick Reference Card

## One-Line Commands

### Build Image
```powershell
.\scripts\build-alpine-test.ps1
```

### Verify Build
```powershell
.\scripts\verify-build-success.ps1
```

### Test Functionality
```powershell
.\scripts\test-basic-functionality.ps1
```

### Cleanup
```powershell
docker stop npm-test && docker rm npm-test
```

## Manual Commands

### Build
```bash
docker build \
  --build-arg NGINX_VERSION=1.29.4 \
  --build-arg BUILD_NUMBER=20 \
  --build-arg NGINX_ENCODED_TAG=nginx-mainline-mk%2F1.29.4-20 \
  --build-arg NPM_VERSION=v2.13.6 \
  --build-arg BUILD_VERSION=2.13.6 \
  --build-arg BUILD_COMMIT=$(git rev-parse HEAD) \
  --build-arg BUILD_DATE=$(date -u +"%Y-%m-%dT%H:%M:%SZ") \
  --tag npm-unified:alpine-test \
  .
```

### Run
```bash
docker run -d --name npm-test -p 81:81 -p 80:80 -p 443:443 npm-unified:alpine-test
```

### Test
```bash
docker logs npm-test
docker exec npm-test nginx -t
curl http://localhost:81/api/health
```

### Cleanup
```bash
docker stop npm-test && docker rm npm-test
```

## Success Indicators

### Build Success ✅
- All stages show `DONE`
- `nginx -t` passes
- Image created
- Size ~200-300 MB

### Test Success ✅
- Container running
- Nginx process active
- Health check 200 OK
- No critical errors

## Troubleshooting

### Build Fails
```bash
docker build --no-cache ...
```

### Container Exits
```bash
docker logs npm-test
```

### Health Check Fails
```bash
# Wait 60 seconds, then retry
curl http://localhost:81/api/health
```

## Documentation

- **Build Guide:** `docs/task-4.1-build-verification-guide.md`
- **Test Guide:** `docs/task-4.2-functionality-verification-guide.md`
- **Full Summary:** `docs/task-4-checkpoint-summary.md`

## Expected Results

| Metric | Expected Value |
|--------|----------------|
| Build Time | 8-15 minutes |
| Image Size | 200-300 MB |
| Startup Time | 10-30 seconds |
| Memory Usage | 100-200 MB |
| CPU Usage | <5% idle |

## Next Steps

After Task 4 success:
1. Mark task complete
2. Proceed to Task 5
3. Test core functionality
