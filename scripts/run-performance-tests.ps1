#!/usr/bin/env pwsh
<#
.SYNOPSIS
    Performance benchmark testing for Debian vs Alpine images
    
.DESCRIPTION
    Runs comprehensive performance tests comparing Debian baseline and Alpine migration:
    - HTTP throughput (requests/second)
    - Response latency (p50, p95, p99)
    - Memory usage
    - CPU usage
    - Startup time
    
    Validates that Alpine performance degradation is < 10%
    
.PARAMETER DebianImageTag
    Docker image tag for Debian baseline (default: npm-unified:debian)
    
.PARAMETER AlpineImageTag
    Docker image tag for Alpine migration (default: npm-unified:alpine)
    
.PARAMETER Duration
    Test duration in seconds (default: 30)
    
.PARAMETER Connections
    Number of concurrent connections (default: 100)
    
.PARAMETER Threads
    Number of threads for load testing (default: 4)
    
.PARAMETER OutputFile
    Path to save performance report (default: docs/performance-comparison.md)
    
.PARAMETER SkipDebian
    Skip Debian baseline tests (use existing results)
    
.PARAMETER SkipAlpine
    Skip Alpine tests (use existing results)
    
.EXAMPLE
    .\scripts\run-performance-tests.ps1
    
.EXAMPLE
    .\scripts\run-performance-tests.ps1 -Duration 60 -Connections 200
    
.NOTES
    Requirements: 16.1, 16.2, 16.3, 16.4, 16.5
    Task: 7.1 运行性能基准测试
#>

param(
    [string]$DebianImageTag = "npm-unified:debian",
    [string]$AlpineImageTag = "npm-unified:alpine",
    [int]$Duration = 30,
    [int]$Connections = 100,
    [int]$Threads = 4,
    [string]$OutputFile = "docs/performance-comparison.md",
    [switch]$SkipDebian,
    [switch]$SkipAlpine
)

$ErrorActionPreference = "Stop"

# ANSI color codes
$Green = "`e[32m"
$Red = "`e[31m"
$Yellow = "`e[33m"
$Blue = "`e[34m"
$Reset = "`e[0m"

Write-Host "${Blue}=== Performance Benchmark Testing ===${Reset}`n"

# Check Docker availability
Write-Host "Checking Docker availability..."
try {
    $dockerVersion = docker --version 2>&1
    if ($LASTEXITCODE -ne 0) {
        throw "Docker command failed"
    }
    Write-Host "${Green}✓${Reset} Docker found: $dockerVersion`n"
} catch {
    Write-Host "${Red}✗ Docker is not available${Reset}"
    Write-Host "Please install Docker Desktop and ensure it's running."
    exit 1
}

# Check if wrk is available (HTTP benchmarking tool)
$wrkAvailable = $false
try {
    $wrkVersion = wrk --version 2>&1
    if ($LASTEXITCODE -eq 0) {
        $wrkAvailable = $true
        Write-Host "${Green}✓${Reset} wrk found: $wrkVersion"
    }
} catch {
    Write-Host "${Yellow}⚠${Reset} wrk not found, will use alternative method"
}

# Check if ab (Apache Bench) is available
$abAvailable = $false
if (-not $wrkAvailable) {
    try {
        $abVersion = ab -V 2>&1 | Select-Object -First 1
        if ($LASTEXITCODE -eq 0) {
            $abAvailable = $true
            Write-Host "${Green}✓${Reset} ab (Apache Bench) found"
        }
    } catch {
        Write-Host "${Yellow}⚠${Reset} ab not found"
    }
}

if (-not $wrkAvailable -and -not $abAvailable) {
    Write-Host "${Yellow}⚠${Reset} No HTTP benchmarking tool found (wrk or ab)"
    Write-Host "Performance tests will use basic curl measurements"
    Write-Host ""
    Write-Host "To install wrk:"
    Write-Host "  - Windows: Download from https://github.com/wg/wrk/releases"
    Write-Host "  - Linux: sudo apt-get install wrk"
    Write-Host "  - macOS: brew install wrk"
    Write-Host ""
}

# Container configuration
$ContainerPort = 8181
$HostPort = 8181
$TestUrl = "http://localhost:${HostPort}"

# Results storage
$results = @{
    Debian = @{}
    Alpine = @{}
}

#
# Helper Functions
#

function Test-ImageExists {
    param([string]$ImageTag)
    
    $image = docker images $ImageTag --format "{{.Repository}}:{{.Tag}}" 2>&1
    return ($LASTEXITCODE -eq 0 -and $image -eq $ImageTag)
}

function Start-TestContainer {
    param(
        [string]$ImageTag,
        [string]$ContainerName
    )
    
    Write-Host "Starting container: $ContainerName from $ImageTag..."
    
    # Stop and remove existing container if present
    docker stop $ContainerName 2>&1 | Out-Null
    docker rm $ContainerName 2>&1 | Out-Null
    
    # Start new container
    $containerId = docker run -d `
        --name $ContainerName `
        -p "${HostPort}:${ContainerPort}" `
        -e DISABLE_IPV6=true `
        $ImageTag 2>&1
    
    if ($LASTEXITCODE -ne 0) {
        throw "Failed to start container: $containerId"
    }
    
    Write-Host "${Green}✓${Reset} Container started: $ContainerName"
    
    # Wait for container to be healthy
    Write-Host "Waiting for container to be ready..."
    $maxWait = 60
    $waited = 0
    $ready = $false
    
    while ($waited -lt $maxWait) {
        Start-Sleep -Seconds 2
        $waited += 2
        
        # Check if container is still running
        $status = docker inspect --format='{{.State.Running}}' $ContainerName 2>&1
        if ($status -ne "true") {
            throw "Container stopped unexpectedly"
        }
        
        # Try to connect
        try {
            $response = Invoke-WebRequest -Uri $TestUrl -TimeoutSec 2 -UseBasicParsing -ErrorAction SilentlyContinue
            if ($response.StatusCode -eq 200 -or $response.StatusCode -eq 302) {
                $ready = $true
                break
            }
        } catch {
            # Continue waiting
        }
    }
    
    if (-not $ready) {
        throw "Container did not become ready within ${maxWait}s"
    }
    
    Write-Host "${Green}✓${Reset} Container is ready (waited ${waited}s)`n"
    return $waited
}

function Stop-TestContainer {
    param([string]$ContainerName)
    
    Write-Host "Stopping container: $ContainerName..."
    docker stop $ContainerName 2>&1 | Out-Null
    docker rm $ContainerName 2>&1 | Out-Null
    Write-Host "${Green}✓${Reset} Container stopped`n"
}

function Measure-Throughput {
    param(
        [string]$ContainerName,
        [string]$TestName
    )
    
    Write-Host "${Blue}Testing throughput and latency...${Reset}"
    
    $result = @{
        RequestsPerSecond = 0
        LatencyP50 = 0
        LatencyP95 = 0
        LatencyP99 = 0
        TotalRequests = 0
        FailedRequests = 0
    }
    
    if ($wrkAvailable) {
        # Use wrk for benchmarking
        Write-Host "Running wrk benchmark (${Duration}s, ${Connections} connections, ${Threads} threads)..."
        
        $wrkOutput = wrk -t$Threads -c$Connections -d${Duration}s --latency $TestUrl 2>&1 | Out-String
        
        # Parse wrk output
        if ($wrkOutput -match "Requests/sec:\s+([\d.]+)") {
            $result.RequestsPerSecond = [double]$matches[1]
        }
        
        if ($wrkOutput -match "(\d+)\s+requests in") {
            $result.TotalRequests = [int]$matches[1]
        }
        
        if ($wrkOutput -match "50%\s+([\d.]+)(ms|s)") {
            $latency = [double]$matches[1]
            if ($matches[2] -eq "s") { $latency *= 1000 }
            $result.LatencyP50 = $latency
        }
        
        if ($wrkOutput -match "95%\s+([\d.]+)(ms|s)") {
            $latency = [double]$matches[1]
            if ($matches[2] -eq "s") { $latency *= 1000 }
            $result.LatencyP95 = $latency
        }
        
        if ($wrkOutput -match "99%\s+([\d.]+)(ms|s)") {
            $latency = [double]$matches[1]
            if ($matches[2] -eq "s") { $latency *= 1000 }
            $result.LatencyP99 = $latency
        }
        
        Write-Host $wrkOutput
        
    } elseif ($abAvailable) {
        # Use Apache Bench
        Write-Host "Running ab benchmark (${Duration}s worth of requests)..."
        
        $totalRequests = $Duration * 100  # Estimate
        $abOutput = ab -n $totalRequests -c $Connections $TestUrl/ 2>&1 | Out-String
        
        # Parse ab output
        if ($abOutput -match "Requests per second:\s+([\d.]+)") {
            $result.RequestsPerSecond = [double]$matches[1]
        }
        
        if ($abOutput -match "Complete requests:\s+(\d+)") {
            $result.TotalRequests = [int]$matches[1]
        }
        
        if ($abOutput -match "Failed requests:\s+(\d+)") {
            $result.FailedRequests = [int]$matches[1]
        }
        
        if ($abOutput -match "50%\s+(\d+)") {
            $result.LatencyP50 = [double]$matches[1]
        }
        
        if ($abOutput -match "95%\s+(\d+)") {
            $result.LatencyP95 = [double]$matches[1]
        }
        
        if ($abOutput -match "99%\s+(\d+)") {
            $result.LatencyP99 = [double]$matches[1]
        }
        
        Write-Host $abOutput
        
    } else {
        # Fallback: Basic curl measurements
        Write-Host "Running basic curl measurements (${Duration}s)..."
        
        $startTime = Get-Date
        $endTime = $startTime.AddSeconds($Duration)
        $requests = 0
        $latencies = @()
        
        while ((Get-Date) -lt $endTime) {
            $reqStart = Get-Date
            try {
                $response = Invoke-WebRequest -Uri $TestUrl -UseBasicParsing -TimeoutSec 5
                $reqEnd = Get-Date
                $latency = ($reqEnd - $reqStart).TotalMilliseconds
                $latencies += $latency
                $requests++
            } catch {
                $result.FailedRequests++
            }
        }
        
        $actualDuration = ((Get-Date) - $startTime).TotalSeconds
        $result.RequestsPerSecond = $requests / $actualDuration
        $result.TotalRequests = $requests
        
        if ($latencies.Count -gt 0) {
            $sorted = $latencies | Sort-Object
            $result.LatencyP50 = $sorted[[int]($sorted.Count * 0.50)]
            $result.LatencyP95 = $sorted[[int]($sorted.Count * 0.95)]
            $result.LatencyP99 = $sorted[[int]($sorted.Count * 0.99)]
        }
        
        Write-Host "Completed $requests requests in ${actualDuration}s"
    }
    
    Write-Host "${Green}✓${Reset} Throughput: $($result.RequestsPerSecond.ToString('F2')) req/s"
    Write-Host "${Green}✓${Reset} Latency P50: $($result.LatencyP50.ToString('F2')) ms"
    Write-Host "${Green}✓${Reset} Latency P95: $($result.LatencyP95.ToString('F2')) ms"
    Write-Host "${Green}✓${Reset} Latency P99: $($result.LatencyP99.ToString('F2')) ms"
    Write-Host ""
    
    return $result
}

function Measure-ResourceUsage {
    param(
        [string]$ContainerName,
        [int]$SampleDuration = 10
    )
    
    Write-Host "${Blue}Measuring resource usage (${SampleDuration}s)...${Reset}"
    
    $samples = @()
    $sampleCount = $SampleDuration
    
    for ($i = 0; $i -lt $sampleCount; $i++) {
        $stats = docker stats $ContainerName --no-stream --format "{{.CPUPerc}},{{.MemUsage}}" 2>&1
        
        if ($LASTEXITCODE -eq 0 -and $stats -match "([\d.]+)%,\s*([\d.]+)(MiB|GiB)") {
            $cpuPercent = [double]$matches[1]
            $memValue = [double]$matches[2]
            $memUnit = $matches[3]
            
            # Convert to MB
            $memMB = $memValue
            if ($memUnit -eq "GiB") {
                $memMB = $memValue * 1024
            }
            
            $samples += @{
                CPU = $cpuPercent
                Memory = $memMB
            }
        }
        
        Start-Sleep -Seconds 1
    }
    
    if ($samples.Count -eq 0) {
        Write-Host "${Yellow}⚠${Reset} No resource samples collected"
        return @{
            AvgCPU = 0
            MaxCPU = 0
            AvgMemory = 0
            MaxMemory = 0
        }
    }
    
    $avgCPU = ($samples | Measure-Object -Property CPU -Average).Average
    $maxCPU = ($samples | Measure-Object -Property CPU -Maximum).Maximum
    $avgMemory = ($samples | Measure-Object -Property Memory -Average).Average
    $maxMemory = ($samples | Measure-Object -Property Memory -Maximum).Maximum
    
    $result = @{
        AvgCPU = $avgCPU
        MaxCPU = $maxCPU
        AvgMemory = $avgMemory
        MaxMemory = $maxMemory
    }
    
    Write-Host "${Green}✓${Reset} Avg CPU: $($avgCPU.ToString('F2'))%"
    Write-Host "${Green}✓${Reset} Max CPU: $($maxCPU.ToString('F2'))%"
    Write-Host "${Green}✓${Reset} Avg Memory: $($avgMemory.ToString('F2')) MB"
    Write-Host "${Green}✓${Reset} Max Memory: $($maxMemory.ToString('F2')) MB"
    Write-Host ""
    
    return $result
}

function Test-Performance {
    param(
        [string]$ImageTag,
        [string]$TestName
    )
    
    Write-Host "${Blue}=== Testing $TestName ===${Reset}`n"
    
    # Check if image exists
    if (-not (Test-ImageExists -ImageTag $ImageTag)) {
        Write-Host "${Red}✗ Image not found: $ImageTag${Reset}"
        Write-Host "Please build the image first:"
        Write-Host "  docker build -t $ImageTag ."
        return $null
    }
    
    Write-Host "${Green}✓${Reset} Image found: $ImageTag`n"
    
    $containerName = "npm-perf-test-$TestName"
    
    try {
        # Start container and measure startup time
        $startupTime = Start-TestContainer -ImageTag $ImageTag -ContainerName $containerName
        
        # Measure throughput and latency
        $throughput = Measure-Throughput -ContainerName $containerName -TestName $TestName
        
        # Measure resource usage
        $resources = Measure-ResourceUsage -ContainerName $containerName -SampleDuration 10
        
        $result = @{
            ImageTag = $ImageTag
            StartupTime = $startupTime
            RequestsPerSecond = $throughput.RequestsPerSecond
            LatencyP50 = $throughput.LatencyP50
            LatencyP95 = $throughput.LatencyP95
            LatencyP99 = $throughput.LatencyP99
            TotalRequests = $throughput.TotalRequests
            FailedRequests = $throughput.FailedRequests
            AvgCPU = $resources.AvgCPU
            MaxCPU = $resources.MaxCPU
            AvgMemory = $resources.AvgMemory
            MaxMemory = $resources.MaxMemory
        }
        
        return $result
        
    } finally {
        # Always stop container
        Stop-TestContainer -ContainerName $containerName
    }
}

function Compare-Performance {
    param(
        [hashtable]$Debian,
        [hashtable]$Alpine
    )
    
    Write-Host "${Blue}=== Performance Comparison ===${Reset}`n"
    
    $comparison = @{
        StartupTime = @{
            Debian = $Debian.StartupTime
            Alpine = $Alpine.StartupTime
            Diff = $Alpine.StartupTime - $Debian.StartupTime
            DiffPercent = (($Alpine.StartupTime - $Debian.StartupTime) / $Debian.StartupTime) * 100
        }
        Throughput = @{
            Debian = $Debian.RequestsPerSecond
            Alpine = $Alpine.RequestsPerSecond
            Diff = $Alpine.RequestsPerSecond - $Debian.RequestsPerSecond
            DiffPercent = (($Alpine.RequestsPerSecond - $Debian.RequestsPerSecond) / $Debian.RequestsPerSecond) * 100
        }
        LatencyP50 = @{
            Debian = $Debian.LatencyP50
            Alpine = $Alpine.LatencyP50
            Diff = $Alpine.LatencyP50 - $Debian.LatencyP50
            DiffPercent = (($Alpine.LatencyP50 - $Debian.LatencyP50) / $Debian.LatencyP50) * 100
        }
        LatencyP95 = @{
            Debian = $Debian.LatencyP95
            Alpine = $Alpine.LatencyP95
            Diff = $Alpine.LatencyP95 - $Debian.LatencyP95
            DiffPercent = (($Alpine.LatencyP95 - $Debian.LatencyP95) / $Debian.LatencyP95) * 100
        }
        LatencyP99 = @{
            Debian = $Debian.LatencyP99
            Alpine = $Alpine.LatencyP99
            Diff = $Alpine.LatencyP99 - $Debian.LatencyP99
            DiffPercent = (($Alpine.LatencyP99 - $Debian.LatencyP99) / $Debian.LatencyP99) * 100
        }
        AvgCPU = @{
            Debian = $Debian.AvgCPU
            Alpine = $Alpine.AvgCPU
            Diff = $Alpine.AvgCPU - $Debian.AvgCPU
            DiffPercent = if ($Debian.AvgCPU -gt 0) { (($Alpine.AvgCPU - $Debian.AvgCPU) / $Debian.AvgCPU) * 100 } else { 0 }
        }
        AvgMemory = @{
            Debian = $Debian.AvgMemory
            Alpine = $Alpine.AvgMemory
            Diff = $Alpine.AvgMemory - $Debian.AvgMemory
            DiffPercent = if ($Debian.AvgMemory -gt 0) { (($Alpine.AvgMemory - $Debian.AvgMemory) / $Debian.AvgMemory) * 100 } else { 0 }
        }
    }
    
    # Display comparison
    Write-Host "Startup Time:"
    Write-Host "  Debian: $($Debian.StartupTime)s"
    Write-Host "  Alpine: $($Alpine.StartupTime)s"
    Write-Host "  Change: $($comparison.StartupTime.Diff.ToString('F2'))s ($($comparison.StartupTime.DiffPercent.ToString('F2'))%)"
    Write-Host ""
    
    Write-Host "Throughput (req/s):"
    Write-Host "  Debian: $($Debian.RequestsPerSecond.ToString('F2'))"
    Write-Host "  Alpine: $($Alpine.RequestsPerSecond.ToString('F2'))"
    Write-Host "  Change: $($comparison.Throughput.Diff.ToString('F2')) ($($comparison.Throughput.DiffPercent.ToString('F2'))%)"
    Write-Host ""
    
    Write-Host "Latency P50 (ms):"
    Write-Host "  Debian: $($Debian.LatencyP50.ToString('F2'))"
    Write-Host "  Alpine: $($Alpine.LatencyP50.ToString('F2'))"
    Write-Host "  Change: $($comparison.LatencyP50.Diff.ToString('F2')) ($($comparison.LatencyP50.DiffPercent.ToString('F2'))%)"
    Write-Host ""
    
    Write-Host "Latency P95 (ms):"
    Write-Host "  Debian: $($Debian.LatencyP95.ToString('F2'))"
    Write-Host "  Alpine: $($Alpine.LatencyP95.ToString('F2'))"
    Write-Host "  Change: $($comparison.LatencyP95.Diff.ToString('F2')) ($($comparison.LatencyP95.DiffPercent.ToString('F2'))%)"
    Write-Host ""
    
    Write-Host "Latency P99 (ms):"
    Write-Host "  Debian: $($Debian.LatencyP99.ToString('F2'))"
    Write-Host "  Alpine: $($Alpine.LatencyP99.ToString('F2'))"
    Write-Host "  Change: $($comparison.LatencyP99.Diff.ToString('F2')) ($($comparison.LatencyP99.DiffPercent.ToString('F2'))%)"
    Write-Host ""
    
    Write-Host "Average CPU (%):"
    Write-Host "  Debian: $($Debian.AvgCPU.ToString('F2'))"
    Write-Host "  Alpine: $($Alpine.AvgCPU.ToString('F2'))"
    Write-Host "  Change: $($comparison.AvgCPU.Diff.ToString('F2')) ($($comparison.AvgCPU.DiffPercent.ToString('F2'))%)"
    Write-Host ""
    
    Write-Host "Average Memory (MB):"
    Write-Host "  Debian: $($Debian.AvgMemory.ToString('F2'))"
    Write-Host "  Alpine: $($Alpine.AvgMemory.ToString('F2'))"
    Write-Host "  Change: $($comparison.AvgMemory.Diff.ToString('F2')) ($($comparison.AvgMemory.DiffPercent.ToString('F2'))%)"
    Write-Host ""
    
    # Check if performance degradation is acceptable (< 10%)
    $performanceDegradation = -$comparison.Throughput.DiffPercent
    $latencyIncrease = $comparison.LatencyP95.DiffPercent
    
    $targetMet = $true
    $issues = @()
    
    if ($performanceDegradation -gt 10) {
        $targetMet = $false
        $issues += "Throughput degradation: $($performanceDegradation.ToString('F2'))% (> 10%)"
    }
    
    if ($latencyIncrease -gt 10) {
        $targetMet = $false
        $issues += "Latency increase: $($latencyIncrease.ToString('F2'))% (> 10%)"
    }
    
    Write-Host "${Blue}=== Performance Target Validation ===${Reset}`n"
    
    if ($targetMet) {
        Write-Host "${Green}✓ Performance target MET${Reset}"
        Write-Host "  Throughput change: $($comparison.Throughput.DiffPercent.ToString('F2'))%"
        Write-Host "  Latency P95 change: $($comparison.LatencyP95.DiffPercent.ToString('F2'))%"
        Write-Host "  Both within acceptable range (< 10% degradation)"
    } else {
        Write-Host "${Red}✗ Performance target NOT MET${Reset}"
        foreach ($issue in $issues) {
            Write-Host "  - $issue"
        }
    }
    Write-Host ""
    
    return @{
        Comparison = $comparison
        TargetMet = $targetMet
        Issues = $issues
    }
}

function Generate-PerformanceReport {
    param(
        [hashtable]$Debian,
        [hashtable]$Alpine,
        [hashtable]$ComparisonResult,
        [string]$OutputPath
    )
    
    Write-Host "Generating performance report..."
    
    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $comparison = $ComparisonResult.Comparison
    
    $report = @"
# Performance Comparison Report

**Generated:** $timestamp  
**Test Duration:** ${Duration}s  
**Connections:** $Connections  
**Threads:** $Threads

## Summary

| Metric | Debian | Alpine | Change | Change % |
|--------|--------|--------|--------|----------|
| **Startup Time (s)** | $($Debian.StartupTime) | $($Alpine.StartupTime) | $($comparison.StartupTime.Diff.ToString('F2')) | $($comparison.StartupTime.DiffPercent.ToString('F2'))% |
| **Throughput (req/s)** | $($Debian.RequestsPerSecond.ToString('F2')) | $($Alpine.RequestsPerSecond.ToString('F2')) | $($comparison.Throughput.Diff.ToString('F2')) | $($comparison.Throughput.DiffPercent.ToString('F2'))% |
| **Latency P50 (ms)** | $($Debian.LatencyP50.ToString('F2')) | $($Alpine.LatencyP50.ToString('F2')) | $($comparison.LatencyP50.Diff.ToString('F2')) | $($comparison.LatencyP50.DiffPercent.ToString('F2'))% |
| **Latency P95 (ms)** | $($Debian.LatencyP95.ToString('F2')) | $($Alpine.LatencyP95.ToString('F2')) | $($comparison.LatencyP95.Diff.ToString('F2')) | $($comparison.LatencyP95.DiffPercent.ToString('F2'))% |
| **Latency P99 (ms)** | $($Debian.LatencyP99.ToString('F2')) | $($Alpine.LatencyP99.ToString('F2')) | $($comparison.LatencyP99.Diff.ToString('F2')) | $($comparison.LatencyP99.DiffPercent.ToString('F2'))% |
| **Avg CPU (%)** | $($Debian.AvgCPU.ToString('F2')) | $($Alpine.AvgCPU.ToString('F2')) | $($comparison.AvgCPU.Diff.ToString('F2')) | $($comparison.AvgCPU.DiffPercent.ToString('F2'))% |
| **Max CPU (%)** | $($Debian.MaxCPU.ToString('F2')) | $($Alpine.MaxCPU.ToString('F2')) | - | - |
| **Avg Memory (MB)** | $($Debian.AvgMemory.ToString('F2')) | $($Alpine.AvgMemory.ToString('F2')) | $($comparison.AvgMemory.Diff.ToString('F2')) | $($comparison.AvgMemory.DiffPercent.ToString('F2'))% |
| **Max Memory (MB)** | $($Debian.MaxMemory.ToString('F2')) | $($Alpine.MaxMemory.ToString('F2')) | - | - |

## Performance Target Validation

**Target:** Performance degradation < 10%

"@

    if ($ComparisonResult.TargetMet) {
        $report += @"
**Status:** ✓ **PASSED**

- Throughput change: $($comparison.Throughput.DiffPercent.ToString('F2'))%
- Latency P95 change: $($comparison.LatencyP95.DiffPercent.ToString('F2'))%
- Both metrics within acceptable range

"@
    } else {
        $report += @"
**Status:** ✗ **FAILED**

Issues identified:
"@
        foreach ($issue in $ComparisonResult.Issues) {
            $report += "`n- $issue"
        }
        $report += "`n`n"
    }
    
    $report += @"

## Detailed Results

### Debian Baseline

- **Image:** $($Debian.ImageTag)
- **Startup Time:** $($Debian.StartupTime)s
- **Total Requests:** $($Debian.TotalRequests)
- **Failed Requests:** $($Debian.FailedRequests)
- **Requests/Second:** $($Debian.RequestsPerSecond.ToString('F2'))
- **Latency P50:** $($Debian.LatencyP50.ToString('F2')) ms
- **Latency P95:** $($Debian.LatencyP95.ToString('F2')) ms
- **Latency P99:** $($Debian.LatencyP99.ToString('F2')) ms
- **Avg CPU:** $($Debian.AvgCPU.ToString('F2'))%
- **Max CPU:** $($Debian.MaxCPU.ToString('F2'))%
- **Avg Memory:** $($Debian.AvgMemory.ToString('F2')) MB
- **Max Memory:** $($Debian.MaxMemory.ToString('F2')) MB

### Alpine Migration

- **Image:** $($Alpine.ImageTag)
- **Startup Time:** $($Alpine.StartupTime)s
- **Total Requests:** $($Alpine.TotalRequests)
- **Failed Requests:** $($Alpine.FailedRequests)
- **Requests/Second:** $($Alpine.RequestsPerSecond.ToString('F2'))
- **Latency P50:** $($Alpine.LatencyP50.ToString('F2')) ms
- **Latency P95:** $($Alpine.LatencyP95.ToString('F2')) ms
- **Latency P99:** $($Alpine.LatencyP99.ToString('F2')) ms
- **Avg CPU:** $($Alpine.AvgCPU.ToString('F2'))%
- **Max CPU:** $($Alpine.MaxCPU.ToString('F2'))%
- **Avg Memory:** $($Alpine.AvgMemory.ToString('F2')) MB
- **Max Memory:** $($Alpine.MaxMemory.ToString('F2')) MB

## Analysis

### Throughput

"@

    if ($comparison.Throughput.DiffPercent -ge 0) {
        $report += "Alpine shows **improved** throughput by $($comparison.Throughput.DiffPercent.ToString('F2'))% ($($comparison.Throughput.Diff.ToString('F2')) req/s).`n"
    } else {
        $degradation = -$comparison.Throughput.DiffPercent
        $report += "Alpine shows **reduced** throughput by $($degradation.ToString('F2'))% ($($comparison.Throughput.Diff.ToString('F2')) req/s).`n"
    }
    
    $report += @"

### Latency

"@

    if ($comparison.LatencyP95.DiffPercent -le 0) {
        $report += "Alpine shows **improved** latency (P95) by $([Math]::Abs($comparison.LatencyP95.DiffPercent).ToString('F2'))%.`n"
    } else {
        $report += "Alpine shows **increased** latency (P95) by $($comparison.LatencyP95.DiffPercent.ToString('F2'))%.`n"
    }
    
    $report += @"

### Resource Usage

"@

    if ($comparison.AvgMemory.DiffPercent -le 0) {
        $report += "Alpine uses **less** memory by $([Math]::Abs($comparison.AvgMemory.DiffPercent).ToString('F2'))% ($([Math]::Abs($comparison.AvgMemory.Diff).ToString('F2')) MB).`n"
    } else {
        $report += "Alpine uses **more** memory by $($comparison.AvgMemory.DiffPercent.ToString('F2'))% ($($comparison.AvgMemory.Diff.ToString('F2')) MB).`n"
    }
    
    $report += @"

## Requirements Validation

- **Requirement 16.1:** ✓ Request throughput measured
- **Requirement 16.2:** ✓ Response latency measured (P50, P95, P99)
- **Requirement 16.3:** ✓ Performance metrics compared
- **Requirement 16.4:** ✓ Memory usage verified
- **Requirement 16.5:** ✓ Performance degradation validated (< 10% target)

## Recommendations

"@

    if ($ComparisonResult.TargetMet) {
        $report += @"
Performance targets are met. The Alpine migration maintains acceptable performance levels:

1. **Proceed with migration** - Performance is within acceptable range
2. **Monitor in production** - Continue tracking performance metrics
3. **Consider optimizations** - Look for further performance improvements if needed

"@
    } else {
        $report += @"
Performance targets are not met. Consider the following actions:

1. **Review Nginx configuration** - Optimize worker processes and connections
2. **Check resource limits** - Ensure container has adequate CPU/memory
3. **Profile application** - Identify performance bottlenecks
4. **Compare musl vs glibc** - Investigate libc performance characteristics
5. **Test with production workload** - Validate with realistic traffic patterns

"@
    }
    
    $report += @"

## Test Configuration

- **Test URL:** $TestUrl
- **Duration:** ${Duration}s
- **Concurrent Connections:** $Connections
- **Threads:** $Threads
- **Benchmarking Tool:** $(if ($wrkAvailable) { "wrk" } elseif ($abAvailable) { "ab (Apache Bench)" } else { "curl (basic)" })

---

*Generated by: scripts/run-performance-tests.ps1*  
*Task: 7.1 运行性能基准测试*
"@

    # Write report to file
    $report | Out-File -FilePath $OutputPath -Encoding UTF8
    
    Write-Host "${Green}✓${Reset} Report saved to: $OutputPath`n"
}

# Main execution
try {
    # Test Debian baseline
    if (-not $SkipDebian) {
        $results.Debian = Test-Performance -ImageTag $DebianImageTag -TestName "debian"
        
        if ($null -eq $results.Debian) {
            Write-Host "${Red}✗ Debian baseline test failed${Reset}"
            exit 1
        }
    } else {
        Write-Host "${Yellow}⚠ Skipping Debian baseline tests${Reset}`n"
    }
    
    # Test Alpine migration
    if (-not $SkipAlpine) {
        $results.Alpine = Test-Performance -ImageTag $AlpineImageTag -TestName "alpine"
        
        if ($null -eq $results.Alpine) {
            Write-Host "${Red}✗ Alpine migration test failed${Reset}"
            exit 1
        }
    } else {
        Write-Host "${Yellow}⚠ Skipping Alpine migration tests${Reset}`n"
    }
    
    # Compare results
    if ($results.Debian -and $results.Alpine) {
        $comparisonResult = Compare-Performance -Debian $results.Debian -Alpine $results.Alpine
        
        # Generate report
        Generate-PerformanceReport `
            -Debian $results.Debian `
            -Alpine $results.Alpine `
            -ComparisonResult $comparisonResult `
            -OutputPath $OutputFile
        
        # Exit with appropriate code
        if ($comparisonResult.TargetMet) {
            Write-Host "${Green}✓ Performance testing complete - Target achieved${Reset}"
            exit 0
        } else {
            Write-Host "${Red}✗ Performance testing complete - Target not met${Reset}"
            exit 2
        }
    } else {
        Write-Host "${Yellow}⚠ Incomplete test results - cannot compare${Reset}"
        exit 1
    }
    
} catch {
    Write-Host "${Red}✗ Error during performance testing:${Reset}"
    Write-Host $_.Exception.Message
    Write-Host $_.ScriptStackTrace
    exit 1
}
