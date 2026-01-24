# Task 7.1: Performance Baseline Testing Guide

**Task:** 运行性能基准测试  
**Requirements:** 16.1, 16.2, 16.3, 16.4, 16.5  
**Status:** Implementation Complete

## Overview

This guide covers comprehensive performance testing to compare Debian baseline and Alpine migration images. The testing validates that Alpine maintains acceptable performance levels with < 10% degradation.

## Prerequisites

### Required

1. **Docker** - Container runtime
   ```powershell
   docker --version
   ```

2. **Both Images Built**
   - Debian baseline: `npm-unified:debian`
   - Alpine migration: `npm-unified:alpine`

### Optional (Recommended)

3. **wrk** - HTTP benchmarking tool (preferred)
   - Windows: Download from https://github.com/wg/wrk/releases
   - Linux: `sudo apt-get install wrk`
   - macOS: `brew install wrk`

4. **Apache Bench (ab)** - Alternative benchmarking tool
   - Usually included with Apache HTTP Server
   - Windows: Install Apache or use WSL
   - Linux: `sudo apt-get install apache2-utils`

**Note:** If neither wrk nor ab is available, the script will use basic curl measurements (less accurate but functional).

## Quick Start

### Basic Usage

```powershell
# Run with default settings (30s duration, 100 connections)
.\scripts\run-performance-tests.ps1
```

### Custom Configuration

```powershell
# Extended test with more connections
.\scripts\run-performance-tests.ps1 -Duration 60 -Connections 200 -Threads 8
```

### Skip Tests

```powershell
# Skip Debian baseline (use previous results)
.\scripts\run-performance-tests.ps1 -SkipDebian

# Skip Alpine tests
.\scripts\run-performance-tests.ps1 -SkipAlpine
```

## Test Metrics

### 1. Throughput (Requirement 16.1)

**Metric:** Requests per second (req/s)

**Measurement:**
- Total requests completed during test duration
- Calculated as: `total_requests / duration`

**Target:** Alpine throughput should not degrade > 10%

### 2. Latency (Requirement 16.2)

**Metrics:**
- **P50 (Median):** 50% of requests complete within this time
- **P95:** 95% of requests complete within this time
- **P99:** 99% of requests complete within this time

**Unit:** Milliseconds (ms)

**Target:** Alpine latency should not increase > 10%

### 3. Memory Usage (Requirement 16.4)

**Metrics:**
- **Average Memory:** Mean memory usage during test
- **Peak Memory:** Maximum memory usage observed

**Unit:** Megabytes (MB)

**Expected:** Alpine should use less memory (smaller image)

### 4. CPU Usage (Requirement 16.4)

**Metrics:**
- **Average CPU:** Mean CPU utilization during test
- **Peak CPU:** Maximum CPU utilization observed

**Unit:** Percentage (%)

**Expected:** Similar CPU usage between Debian and Alpine

### 5. Startup Time

**Metric:** Time for container to become ready

**Unit:** Seconds (s)

**Expected:** Similar or faster startup for Alpine

## Test Process

### Phase 1: Debian Baseline

1. **Start Container**
   - Pull/verify Debian image
   - Start container on port 8181
   - Wait for health check

2. **Measure Throughput**
   - Run HTTP benchmark (wrk/ab/curl)
   - Record requests/second
   - Record latency percentiles

3. **Measure Resources**
   - Sample CPU usage (10 samples over 10s)
   - Sample memory usage
   - Calculate averages and peaks

4. **Stop Container**
   - Gracefully stop container
   - Clean up resources

### Phase 2: Alpine Migration

Repeat Phase 1 steps with Alpine image.

### Phase 3: Comparison

1. **Calculate Differences**
   - Absolute difference (Alpine - Debian)
   - Percentage change

2. **Validate Targets**
   - Check throughput degradation < 10%
   - Check latency increase < 10%

3. **Generate Report**
   - Summary table
   - Detailed analysis
   - Recommendations

## Expected Results

### Success Scenario

```
=== Performance Comparison ===

Throughput (req/s):
  Debian: 1250.45
  Alpine: 1225.30
  Change: -25.15 (-2.01%)

Latency P95 (ms):
  Debian: 85.23
  Alpine: 87.45
  Change: 2.22 (2.60%)

=== Performance Target Validation ===

✓ Performance target MET
  Throughput change: -2.01%
  Latency P95 change: 2.60%
  Both within acceptable range (< 10% degradation)
```

**Action:** Proceed with migration

### Failure Scenario

```
=== Performance Target Validation ===

✗ Performance target NOT MET
  - Throughput degradation: 12.50% (> 10%)
  - Latency increase: 15.30% (> 10%)
```

**Action:** Investigate and optimize before proceeding

## Interpreting Results

### Throughput Analysis

**Good:**
- Change: -5% to +10%
- Indicates similar or better performance

**Acceptable:**
- Change: -10% to -5%
- Minor degradation, within target

**Concerning:**
- Change: < -10%
- Significant degradation, requires investigation

### Latency Analysis

**Good:**
- P95 change: -10% to +5%
- Similar or better response times

**Acceptable:**
- P95 change: +5% to +10%
- Slight increase, within target

**Concerning:**
- P95 change: > +10%
- Significant slowdown, requires investigation

### Memory Analysis

**Expected:**
- Alpine uses 10-30% less memory
- Due to smaller base image and libraries

**Concerning:**
- Alpine uses more memory than Debian
- May indicate memory leak or inefficiency

### CPU Analysis

**Expected:**
- Similar CPU usage (±5%)
- musl libc may have slight differences

**Concerning:**
- Alpine uses significantly more CPU (> 10%)
- May indicate inefficient code paths

## Troubleshooting

### Issue: Container Won't Start

**Symptoms:**
- Container stops immediately
- Health check never passes

**Solutions:**
1. Check container logs:
   ```powershell
   docker logs npm-perf-test-debian
   docker logs npm-perf-test-alpine
   ```

2. Try manual start:
   ```powershell
   docker run -it --rm -p 8181:8181 npm-unified:alpine
   ```

3. Verify image integrity:
   ```powershell
   docker inspect npm-unified:alpine
   ```

### Issue: Port Already in Use

**Symptoms:**
- Error: "port is already allocated"

**Solutions:**
1. Stop conflicting container:
   ```powershell
   docker ps
   docker stop <container_id>
   ```

2. Change test port:
   - Edit script: `$HostPort = 8182`

### Issue: Low Throughput

**Symptoms:**
- Very low requests/second (< 100)
- High latency (> 1000ms)

**Possible Causes:**
1. **Container resource limits**
   - Check: `docker stats`
   - Solution: Increase Docker resources

2. **Network issues**
   - Check: `ping localhost`
   - Solution: Restart Docker networking

3. **Application not ready**
   - Check: Increase startup wait time
   - Solution: Verify health endpoint

### Issue: Inconsistent Results

**Symptoms:**
- Large variance between runs
- Unpredictable performance

**Solutions:**
1. **Increase test duration**
   ```powershell
   .\scripts\run-performance-tests.ps1 -Duration 60
   ```

2. **Reduce background load**
   - Close other applications
   - Stop unnecessary services

3. **Run multiple iterations**
   - Average results from 3-5 runs

### Issue: wrk/ab Not Found

**Symptoms:**
- Warning: "No HTTP benchmarking tool found"
- Falls back to basic curl measurements

**Impact:**
- Less accurate measurements
- No detailed latency percentiles

**Solutions:**
1. **Install wrk (recommended)**
   - Windows: Download binary, add to PATH
   - Linux: `sudo apt-get install wrk`
   - macOS: `brew install wrk`

2. **Install Apache Bench**
   - Windows: Install Apache HTTP Server
   - Linux: `sudo apt-get install apache2-utils`

3. **Use basic measurements**
   - Acceptable for initial testing
   - Less precise than wrk/ab

## Performance Optimization

### If Throughput is Low

1. **Nginx Configuration**
   ```nginx
   worker_processes auto;
   worker_connections 2048;
   ```

2. **Container Resources**
   ```powershell
   docker run --cpus=2 --memory=2g ...
   ```

3. **Node.js Configuration**
   ```bash
   NODE_OPTIONS="--max-old-space-size=1024"
   ```

### If Latency is High

1. **Check Database Connections**
   - Optimize connection pooling
   - Reduce query complexity

2. **Enable Caching**
   - Nginx proxy cache
   - Application-level caching

3. **Review Middleware**
   - Remove unnecessary middleware
   - Optimize request processing

### If Memory Usage is High

1. **Check for Leaks**
   ```powershell
   docker stats --no-stream npm-perf-test-alpine
   ```

2. **Optimize Node.js**
   - Reduce heap size if over-allocated
   - Enable garbage collection tuning

3. **Review Dependencies**
   - Remove unused packages
   - Use lighter alternatives

## CI/CD Integration

### GitHub Actions Example

```yaml
name: Performance Testing

on: [push, pull_request]

jobs:
  performance:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v3
      
      - name: Install wrk
        run: sudo apt-get install -y wrk
      
      - name: Build Debian baseline
        run: docker build -f Dockerfile.debian-backup -t npm-unified:debian .
      
      - name: Build Alpine image
        run: docker build -t npm-unified:alpine .
      
      - name: Run performance tests
        run: |
          pwsh ./scripts/run-performance-tests.ps1 -Duration 30
          
      - name: Upload performance report
        uses: actions/upload-artifact@v3
        with:
          name: performance-report
          path: docs/performance-comparison.md
      
      - name: Check performance target
        run: |
          if [ $? -eq 0 ]; then
            echo "✓ Performance target achieved"
          else
            echo "✗ Performance target not met"
            exit 1
          fi
```

## Requirements Validation

### ✓ Requirement 16.1: Measure Request Throughput

**Implementation:**
- `Measure-Throughput` function
- Uses wrk/ab/curl to measure req/s
- Records total requests and duration

**Validation:**
```powershell
$throughput = Measure-Throughput -ContainerName "test"
# Returns: RequestsPerSecond, TotalRequests, FailedRequests
```

### ✓ Requirement 16.2: Measure Response Latency

**Implementation:**
- Captures P50, P95, P99 percentiles
- Measured in milliseconds
- Parsed from wrk/ab output

**Validation:**
```powershell
# Result includes:
# - LatencyP50: 50th percentile
# - LatencyP95: 95th percentile
# - LatencyP99: 99th percentile
```

### ✓ Requirement 16.3: Compare Performance Metrics

**Implementation:**
- `Compare-Performance` function
- Calculates absolute and percentage differences
- Compares all metrics side-by-side

**Validation:**
```powershell
$comparison = Compare-Performance -Debian $debianResults -Alpine $alpineResults
# Returns: Comparison table with all metrics
```

### ✓ Requirement 16.4: Verify Memory Usage

**Implementation:**
- `Measure-ResourceUsage` function
- Samples memory every second for 10s
- Calculates average and peak

**Validation:**
```powershell
$resources = Measure-ResourceUsage -ContainerName "test"
# Returns: AvgMemory, MaxMemory (in MB)
```

### ✓ Requirement 16.5: Validate Performance Degradation < 10%

**Implementation:**
- Checks throughput degradation
- Checks latency increase
- Sets target met flag

**Validation:**
```powershell
if ($performanceDegradation -gt 10) {
    $targetMet = $false
}
# Exit code: 0 = target met, 2 = target not met
```

## Output Files

### Performance Report

**Location:** `docs/performance-comparison.md`

**Contents:**
- Summary table with all metrics
- Detailed results for both images
- Performance analysis
- Target validation
- Recommendations

**Example:**
```markdown
# Performance Comparison Report

## Summary

| Metric | Debian | Alpine | Change | Change % |
|--------|--------|--------|--------|----------|
| Throughput (req/s) | 1250.45 | 1225.30 | -25.15 | -2.01% |
| Latency P95 (ms) | 85.23 | 87.45 | 2.22 | 2.60% |
...
```

## Next Steps

### If Tests Pass

1. Mark Task 7.1 as complete
2. Proceed to Task 8: Security Testing
3. Continue with remaining tasks

### If Tests Fail

1. Review performance report
2. Identify bottlenecks
3. Implement optimizations
4. Re-run tests
5. Repeat until target achieved

## Summary

Task 7.1 provides comprehensive performance testing infrastructure:

- ✓ Automated throughput measurement
- ✓ Latency percentile tracking
- ✓ Resource usage monitoring
- ✓ Side-by-side comparison
- ✓ Target validation (< 10% degradation)
- ✓ Detailed reporting
- ✓ Optimization recommendations

All requirements (16.1-16.5) are validated through the implementation.

---

**Implementation Status:** ✓ Complete  
**Ready for Execution:** Yes (requires Docker and built images)  
**User Action Required:** Build images and run performance tests
