# Concurrency Test Script - Attempts to trigger race conditions
# Sends parallel requests to stress-test the matching engine

param(
    [int]$TotalRequests = 50
)

$baseUrl = "http://localhost:8080/api"

# All orders for the SAME ticker at the SAME price to maximize conflicts
$ticker = "RACE"
$price = 100.00

Write-Host ""
Write-Host "  ============================================================" -ForegroundColor Red
Write-Host "         CONCURRENCY STRESS TEST                              " -ForegroundColor Red
Write-Host "  ============================================================" -ForegroundColor Red
Write-Host ""
Write-Host "  This test sends $TotalRequests parallel requests for the same ticker" -ForegroundColor Yellow
Write-Host "  to try to trigger race conditions in the matching engine." -ForegroundColor Yellow
Write-Host ""
Write-Host "  All orders: $ticker @ $price (to maximize conflicts)" -ForegroundColor DarkGray
Write-Host ""

# Get initial state
Write-Host "  Getting initial state..." -ForegroundColor DarkGray
try {
    $initialOrders = Invoke-RestMethod -Uri "$baseUrl/orders" -Method GET -ErrorAction SilentlyContinue
    $initialTransactions = Invoke-RestMethod -Uri "$baseUrl/transactions" -Method GET -ErrorAction SilentlyContinue
} catch {
    $initialOrders = @()
    $initialTransactions = @()
}
$initialOrderCount = if ($initialOrders) { @($initialOrders).Count } else { 0 }
$initialTxCount = if ($initialTransactions) { @($initialTransactions).Count } else { 0 }

Write-Host "  Initial orders: $initialOrderCount" -ForegroundColor DarkGray
Write-Host "  Initial transactions: $initialTxCount" -ForegroundColor DarkGray
Write-Host ""

# Prepare all requests
$traders = @("Trader1", "Trader2", "Trader3", "Trader4", "Trader5")
$requests = @()

for ($i = 1; $i -le $TotalRequests; $i++) {
    $type = if ($i % 2 -eq 0) { "BUY" } else { "SELL" }
    $trader = $traders[($i - 1) % $traders.Count]
    
    $requests += @{
        Num = $i
        Type = $type
        Trader = $trader
        Body = (@{
            type = $type
            ticker = $ticker
            quantity = 100
            price = $price
            traderName = $trader
        } | ConvertTo-Json)
    }
}

Write-Host "  Sending $TotalRequests requests using runspaces (true parallel)..." -ForegroundColor Cyan
Write-Host ""

$overallStart = [System.Diagnostics.Stopwatch]::StartNew()

# Use runspace pool for true parallel execution
$runspacePool = [runspacefactory]::CreateRunspacePool(1, $TotalRequests)
$runspacePool.Open()

$runspaces = @()

$scriptBlock = {
    param($url, $body, $num, $type)
    
    try {
        $stopwatch = [System.Diagnostics.Stopwatch]::StartNew()
        $response = Invoke-WebRequest -Uri $url -Method POST -Body $body -ContentType "application/json" -UseBasicParsing
        $stopwatch.Stop()
        
        $orderData = $response.Content | ConvertFrom-Json
        
        return @{
            Success = $true
            OrderId = $orderData.id
            Type = $type
            Time = $stopwatch.ElapsedMilliseconds
            Num = $num
        }
    }
    catch {
        return @{
            Success = $false
            Error = $_.Exception.Message
            Type = $type
            Num = $num
        }
    }
}

foreach ($req in $requests) {
    $powershell = [powershell]::Create().AddScript($scriptBlock)
    $powershell.AddArgument("$baseUrl/orders")
    $powershell.AddArgument($req.Body)
    $powershell.AddArgument($req.Num)
    $powershell.AddArgument($req.Type)
    $powershell.RunspacePool = $runspacePool
    
    $runspaces += @{
        PowerShell = $powershell
        Handle = $powershell.BeginInvoke()
    }
}

# Wait and collect results
$results = @()
foreach ($rs in $runspaces) {
    $result = $rs.PowerShell.EndInvoke($rs.Handle)
    $results += $result
    $rs.PowerShell.Dispose()
}

$runspacePool.Close()
$runspacePool.Dispose()

$overallStart.Stop()

# Show progress
foreach ($r in ($results | Sort-Object { $_.Num })) {
    if ($r.Success) {
        $color = if ($r.Type -eq "BUY") { "Green" } else { "Red" }
        Write-Host "  [$($r.Num)] " -NoNewline -ForegroundColor White
        Write-Host "$($r.Type) " -NoNewline -ForegroundColor $color
        Write-Host "-> Order #$($r.OrderId) " -NoNewline -ForegroundColor Yellow
        Write-Host "($($r.Time)ms)" -ForegroundColor DarkGray
    } else {
        Write-Host "  [$($r.Num)] FAILED: $($r.Error)" -ForegroundColor Red
    }
}

# Analyze results
$successful = @($results | Where-Object { $_.Success }).Count
$failed = $TotalRequests - $successful

Write-Host ""
Write-Host "  ============================================================" -ForegroundColor Green
Write-Host "                      RESULTS                                 " -ForegroundColor Green
Write-Host "  ============================================================" -ForegroundColor Green
Write-Host ""
Write-Host "  REQUESTS" -ForegroundColor Yellow
Write-Host "  ------------------------------------------------------------"
Write-Host "     Total sent:          $TotalRequests"
Write-Host "     Successful:          " -NoNewline
Write-Host "$successful" -ForegroundColor Green
Write-Host "     Failed:              " -NoNewline
Write-Host "$failed" -ForegroundColor $(if ($failed -gt 0) { "Red" } else { "Green" })
Write-Host "     Total Time:          $([math]::Round($overallStart.Elapsed.TotalSeconds, 2))s"
Write-Host ""

# Wait for matching to complete
Write-Host "  Waiting for matching engine..." -ForegroundColor DarkGray
Start-Sleep -Seconds 3

# Get final state
$finalOrders = Invoke-RestMethod -Uri "$baseUrl/orders" -Method GET
$finalTransactions = Invoke-RestMethod -Uri "$baseUrl/transactions" -Method GET

# Analyze orders for the test ticker
$testOrders = @($finalOrders | Where-Object { $_.ticker -eq $ticker })
$buyOrders = @($testOrders | Where-Object { $_.type -eq "BUY" })
$sellOrders = @($testOrders | Where-Object { $_.type -eq "SELL" })

$totalBuyQty = ($buyOrders | ForEach-Object { $_.quantity } | Measure-Object -Sum).Sum
$totalSellQty = ($sellOrders | ForEach-Object { $_.quantity } | Measure-Object -Sum).Sum
$remainingBuyQty = ($buyOrders | ForEach-Object { $_.remainingQuantity } | Measure-Object -Sum).Sum
$remainingSellQty = ($sellOrders | ForEach-Object { $_.remainingQuantity } | Measure-Object -Sum).Sum

if (-not $totalBuyQty) { $totalBuyQty = 0 }
if (-not $totalSellQty) { $totalSellQty = 0 }
if (-not $remainingBuyQty) { $remainingBuyQty = 0 }
if (-not $remainingSellQty) { $remainingSellQty = 0 }

$filledBuyQty = $totalBuyQty - $remainingBuyQty
$filledSellQty = $totalSellQty - $remainingSellQty

# Get transactions for this ticker
$testTransactions = @($finalTransactions | Where-Object { $_.ticker -eq $ticker })
$transactionQty = ($testTransactions | ForEach-Object { $_.quantity } | Measure-Object -Sum).Sum
if (-not $transactionQty) { $transactionQty = 0 }

Write-Host "  ORDER ANALYSIS for $ticker" -ForegroundColor Yellow
Write-Host "  ------------------------------------------------------------"
Write-Host "     BUY orders:          $($buyOrders.Count) (total qty: $totalBuyQty)"
Write-Host "     SELL orders:         $($sellOrders.Count) (total qty: $totalSellQty)"
Write-Host ""
Write-Host "     Filled BUY qty:      $filledBuyQty"
Write-Host "     Filled SELL qty:     $filledSellQty"
Write-Host "     Transaction qty:     $transactionQty"
Write-Host ""

# Check for inconsistencies
Write-Host "  CONSISTENCY CHECK" -ForegroundColor Yellow
Write-Host "  ------------------------------------------------------------"

$issues = @()

# Check 1: Filled quantities should match
if ($filledBuyQty -ne $filledSellQty) {
    $issues += "BUY filled ($filledBuyQty) != SELL filled ($filledSellQty)"
}

# Check 2: Transaction quantity should match filled quantity
if ($transactionQty -ne $filledBuyQty -and $filledBuyQty -gt 0) {
    $issues += "Transaction qty ($transactionQty) != Filled BUY qty ($filledBuyQty)"
}

# Check 3: No order should have negative remaining quantity
$negativeRemaining = @($testOrders | Where-Object { $_.remainingQuantity -lt 0 })
if ($negativeRemaining.Count -gt 0) {
    $issues += "Found $($negativeRemaining.Count) orders with NEGATIVE remaining quantity!"
}

# Check 4: Remaining quantity should not exceed original quantity
$overFilled = @($testOrders | Where-Object { $_.remainingQuantity -gt $_.quantity })
if ($overFilled.Count -gt 0) {
    $issues += "Found $($overFilled.Count) orders with remaining > original quantity!"
}

if ($issues.Count -eq 0) {
    Write-Host "     " -NoNewline
    Write-Host "ALL CHECKS PASSED" -ForegroundColor Green
    Write-Host ""
    Write-Host "     No race conditions detected in this run." -ForegroundColor Green
    Write-Host "     (Run multiple times with higher requests to stress-test)" -ForegroundColor DarkGray
} else {
    Write-Host "     " -NoNewline
    Write-Host "POTENTIAL RACE CONDITIONS DETECTED!" -ForegroundColor Red
    Write-Host ""
    foreach ($issue in $issues) {
        Write-Host "     - $issue" -ForegroundColor Red
    }
}

Write-Host ""
Write-Host "  ============================================================" -ForegroundColor Green
Write-Host ""
