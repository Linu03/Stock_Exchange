# Visual Load Test Script for PCBE Stock Exchange
# Sends orders with delays for visual demo effect

param(
    [int]$TotalRequests = 30,
    [int]$DelayMs = 200  # Delay between requests in ms
)

$baseUrl = "http://localhost:8080/api"
$ticker = "DEMO"
$price = 100.00
$traders = @("Alice", "Bob", "Charlie", "Diana", "Eve")

Clear-Host
Write-Host ""
Write-Host "  ============================================================" -ForegroundColor Cyan
Write-Host "           PCBE STOCK EXCHANGE - VISUAL DEMO                  " -ForegroundColor Cyan
Write-Host "           Watch the trades flow in your browser!             " -ForegroundColor Cyan
Write-Host "  ============================================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "  Config: $TotalRequests orders, ${DelayMs}ms delay, ticker=$ticker @ " -NoNewline -ForegroundColor DarkGray
Write-Host "$" -NoNewline -ForegroundColor DarkGray
Write-Host "$price" -ForegroundColor DarkGray
Write-Host "  Open browser at " -NoNewline -ForegroundColor DarkGray
Write-Host "http://localhost:5173" -NoNewline -ForegroundColor White
Write-Host " to see live updates" -ForegroundColor DarkGray
Write-Host ""
Write-Host "  Starting in 3 seconds..." -ForegroundColor Yellow
Start-Sleep -Seconds 3
Write-Host ""

$success = 0
$failed = 0

for ($i = 1; $i -le $TotalRequests; $i++) {
    # Alternate BUY and SELL for matching
    if ($i % 2 -eq 1) {
        $type = "BUY"
        $typeColor = "Green"
    } else {
        $type = "SELL"
        $typeColor = "Red"
    }
    
    $quantity = Get-Random -Minimum 50 -Maximum 100
    $trader = $traders[($i - 1) % $traders.Count]
    
    $body = @{
        type = $type
        ticker = $ticker
        quantity = $quantity
        price = $price
        traderName = $trader
    } | ConvertTo-Json
    
    try {
        $response = Invoke-WebRequest -Uri "$baseUrl/orders" -Method POST -Body $body -ContentType "application/json"
        $orderData = $response.Content | ConvertFrom-Json
        $orderId = $orderData.id
        
        Write-Host "  [$i/$TotalRequests] " -NoNewline -ForegroundColor White
        Write-Host "$type " -NoNewline -ForegroundColor $typeColor
        Write-Host "$quantity " -NoNewline -ForegroundColor White
        Write-Host "x " -NoNewline
        Write-Host "$ticker " -NoNewline -ForegroundColor Cyan
        Write-Host "@ " -NoNewline
        Write-Host "$" -NoNewline
        Write-Host "$price " -NoNewline
        Write-Host "by " -NoNewline
        Write-Host "$trader " -NoNewline -ForegroundColor Magenta
        Write-Host "-> #$orderId" -ForegroundColor Yellow
        
        $success++
    }
    catch {
        Write-Host "  [$i/$TotalRequests] " -NoNewline -ForegroundColor White
        Write-Host "FAILED" -ForegroundColor Red
        $failed++
    }
    
    # Visual delay
    Start-Sleep -Milliseconds $DelayMs
}

Write-Host ""
Write-Host "  ------------------------------------------------------------" -ForegroundColor DarkGray
Write-Host "  [OK] Complete: " -NoNewline -ForegroundColor Green
Write-Host "$success successful, " -NoNewline
Write-Host "$failed failed" -ForegroundColor Red

# Fetch transactions
Start-Sleep -Seconds 1
try {
    $transactions = Invoke-RestMethod -Uri "$baseUrl/transactions" -Method GET
    $txCount = if ($transactions) { $transactions.Count } else { 0 }
    Write-Host "  [*] Transactions: " -NoNewline -ForegroundColor Magenta
    Write-Host "$txCount total matched trades"
}
catch {
    Write-Host "  Could not fetch transactions" -ForegroundColor DarkGray
}
Write-Host ""
