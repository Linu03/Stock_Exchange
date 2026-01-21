#!/bin/bash
# Load Test Script for PCBE Stock Exchange
# Simulates concurrent BUY and SELL orders with backend tracking and match report

# Force dot as decimal separator (fixes awk on systems with comma locale)
export LC_NUMERIC=C

TOTAL_REQUESTS=${1:-100}
DELAY_MS=${2:-0}
BASE_URL="http://localhost:8080/api"
TICKERS=("AAPL" "GOOGL" "MSFT" "AMZN" "TSLA")
TRADERS=("Alice" "Bob" "Charlie" "Diana" "Eve" "Frank" "Grace" "Henry")

# Color codes
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
MAGENTA='\033[0;35m'
GRAY='\033[0;90m'
WHITE='\033[1;37m'
NC='\033[0m' # No Color

# Function to get random element from array
get_random() {
    local arr=("$@")
    echo "${arr[RANDOM % ${#arr[@]}]}"
}

# Function to get random price for ticker
get_price() {
    local ticker=$1
    case $ticker in
        "AAPL")  echo "$(awk -v min=145 -v max=155 'BEGIN{srand(); printf "%.2f", min+rand()*(max-min)}')" ;;
        "GOOGL") echo "$(awk -v min=140 -v max=150 'BEGIN{srand(); printf "%.2f", min+rand()*(max-min)}')" ;;
        "MSFT")  echo "$(awk -v min=380 -v max=390 'BEGIN{srand(); printf "%.2f", min+rand()*(max-min)}')" ;;
        "AMZN")  echo "$(awk -v min=175 -v max=185 'BEGIN{srand(); printf "%.2f", min+rand()*(max-min)}')" ;;
        "TSLA")  echo "$(awk -v min=245 -v max=255 'BEGIN{srand(); printf "%.2f", min+rand()*(max-min)}')" ;;
    esac
}

# Function to send order
send_order() {
    local order_num=$1
    local type=$([ $((RANDOM % 2)) -eq 0 ] && echo "BUY" || echo "SELL")
    local ticker=$(get_random "${TICKERS[@]}")
    local quantity=$((RANDOM % 90 + 10))
    local price=$(get_price "$ticker")
    local trader=$(get_random "${TRADERS[@]}")
    
    local body=$(cat <<EOF
{
    "type": "$type",
    "ticker": "$ticker",
    "quantity": $quantity,
    "price": $price,
    "traderName": "$trader"
}
EOF
)
    
    local start_time=$(date +%s%3N)
    # Use temp file to capture headers
    local header_file=$(mktemp)
    local body_response=$(curl -s -D "$header_file" -X POST \
        -H "Content-Type: application/json" \
        -d "$body" \
        -w "\n%{http_code}" \
        "$BASE_URL/orders" 2>/dev/null)
    local end_time=$(date +%s%3N)
    local time_ms=$((end_time - start_time))
    
    local http_code=$(echo "$body_response" | tail -n 1)
    local body_response=$(echo "$body_response" | head -n -1)
    local headers=$(cat "$header_file")
    rm -f "$header_file"
    
    if [ "$http_code" = "200" ] || [ "$http_code" = "201" ]; then
        local order_id=$(echo "$body_response" | grep -o '"id":[0-9]*' | grep -o '[0-9]*')
        local backend_server=$(echo "$headers" | grep -i 'x-backend-server' | sed 's/.*: *//')
        
        local backend_name="backend-?"
        local backend_color=$WHITE
        if [[ $backend_server == *".4:"* ]]; then
            backend_name="backend-1"
            backend_color=$CYAN
        elif [[ $backend_server == *".5:"* ]]; then
            backend_name="backend-2"
            backend_color=$MAGENTA
        fi
        
        local type_color=$GREEN
        [ "$type" = "SELL" ] && type_color=$RED
        
        # Print visual output to stderr (shows in terminal)
        echo -e "${WHITE}[$order_num]${NC} ${backend_color}<$backend_name>${NC} ${type_color}$type${NC} $quantity x $ticker @ \$$price by $trader ${YELLOW}-> Order #$order_id${NC} ${GRAY}(${time_ms}ms)${NC}" >&2
        # Print data to stdout (captured for stats)
        echo "$order_num|SUCCESS|$time_ms|$backend_name|$type|$ticker|$order_id"
    else
        echo -e "${WHITE}[$order_num]${NC} ${RED}FAILED: $http_code${NC}" >&2
        echo "$order_num|FAILED|0|||"
    fi
}

# Get transactions
get_transactions() {
    curl -s "$BASE_URL/transactions" 2>/dev/null
}

clear
echo ""
echo -e "  ${CYAN}============================================================${NC}"
echo -e "  ${CYAN}       PCBE STOCK EXCHANGE - LOAD TEST                      ${NC}"
echo -e "  ${CYAN}       Sending $TOTAL_REQUESTS random orders (delay: ${DELAY_MS}ms)  ${NC}"
echo -e "  ${CYAN}============================================================${NC}"
echo ""
echo -e "  ${GRAY}Price ranges optimized for matching:${NC}"
echo -e "  ${GRAY}  AAPL: \$145-155  GOOGL: \$140-150  MSFT: \$380-390${NC}"
echo -e "  ${GRAY}  AMZN: \$175-185  TSLA: \$245-255${NC}"
echo ""
echo -e "  Legend: ${CYAN}<backend-1>${NC} ${MAGENTA}<backend-2>${NC} ${GREEN}BUY${NC} ${RED}SELL${NC}"
echo -e "  ${GRAY}------------------------------------------------------------${NC}"
echo ""

# Get initial transaction count
initial_tx=$(get_transactions | grep -o '"id"' | wc -l)

# Create temp file for results
results_file=$(mktemp)

# Send requests
overall_start=$(date +%s%3N)
for ((i=1; i<=TOTAL_REQUESTS; i++)); do
    result=$(send_order $i)
    echo "$result" >> "$results_file"
    # Apply delay between requests (if specified)
    if [ $DELAY_MS -gt 0 ] && [ $i -lt $TOTAL_REQUESTS ]; then
        sleep $(awk "BEGIN {printf \"%.3f\", $DELAY_MS/1000}")
    fi
done
overall_end=$(date +%s%3N)
total_time_ms=$((overall_end - overall_start))
total_time=$(awk "BEGIN {printf \"%.2f\", $total_time_ms/1000}")

# Wait for matching
echo ""
echo -e "  ${GRAY}Waiting for order matching to complete...${NC}"
sleep 2

# Get final transactions
final_tx=$(get_transactions | grep -o '"id"' | wc -l)
new_tx=$((final_tx - initial_tx))

# Calculate stats
successful=$(grep -c "|SUCCESS|" "$results_file")
failed=$((TOTAL_REQUESTS - successful))

if [ $successful -gt 0 ]; then
    avg_time=$(awk -F'|' '/SUCCESS/ {sum+=$3; count++} END {if(count>0) printf "%.2f", sum/count; else print 0}' "$results_file")
    min_time=$(awk -F'|' '/SUCCESS/ {print $3}' "$results_file" | sort -n | head -1)
    max_time=$(awk -F'|' '/SUCCESS/ {print $3}' "$results_file" | sort -n | tail -1)
else
    avg_time=0
    min_time=0
    max_time=0
fi

requests_per_sec=$(awk "BEGIN {if($total_time>0) printf \"%.2f\", $TOTAL_REQUESTS/$total_time; else print 0}")

# Backend distribution
backend1=$(grep -c "backend-1" "$results_file")
backend2=$(grep -c "backend-2" "$results_file")
pct1=$(awk "BEGIN {if($successful>0) printf \"%.1f\", ($backend1/$successful)*100; else print 0}")
pct2=$(awk "BEGIN {if($successful>0) printf \"%.1f\", ($backend2/$successful)*100; else print 0}")

# Order types
buy_count=$(grep -c "|BUY|" "$results_file")
sell_count=$(grep -c "|SELL|" "$results_file")

echo ""
echo -e "  ${GREEN}============================================================${NC}"
echo -e "  ${GREEN}                    TEST RESULTS                            ${NC}"
echo -e "  ${GREEN}============================================================${NC}"
echo ""
echo -e "  ${YELLOW}PERFORMANCE${NC}"
echo -e "  ${GRAY}------------------------------------------------------------${NC}"
echo -e "     Total Requests:      $TOTAL_REQUESTS"
echo -e "     Successful:          ${GREEN}$successful${NC}"
[ $failed -gt 0 ] && failed_color=$RED || failed_color=$GREEN
echo -e "     Failed:              ${failed_color}$failed${NC}"
echo -e "     Total Time:          ${total_time}s"
echo -e "     Requests/Second:     ${CYAN}$requests_per_sec${NC}"
echo ""
echo -e "  ${YELLOW}RESPONSE TIMES${NC}"
echo -e "  ${GRAY}------------------------------------------------------------${NC}"
echo -e "     Average:             ${avg_time}ms"
echo -e "     Fastest:             ${min_time}ms"
echo -e "     Slowest:             ${max_time}ms"
echo ""
echo -e "  ${YELLOW}LOAD BALANCING${NC}"
echo -e "  ${GRAY}------------------------------------------------------------${NC}"
echo -e "     backend-1:           ${CYAN}$backend1 requests${NC} ${GRAY}($pct1%)${NC}"
echo -e "     backend-2:           ${MAGENTA}$backend2 requests${NC} ${GRAY}($pct2%)${NC}"
echo ""
echo -e "  ${YELLOW}ORDER TYPES${NC}"
echo -e "  ${GRAY}------------------------------------------------------------${NC}"
echo -e "     BUY orders:          ${GREEN}$buy_count${NC}"
echo -e "     SELL orders:         ${RED}$sell_count${NC}"
echo ""
echo -e "  ${YELLOW}TICKERS${NC}"
echo -e "  ${GRAY}------------------------------------------------------------${NC}"
for ticker in "${TICKERS[@]}"; do
    count=$(grep -c "|$ticker|" "$results_file")
    if [ $count -gt 0 ]; then
        echo -e "     $ticker:              $count orders"
    fi
done
echo ""
echo -e "  ${MAGENTA}============================================================${NC}"
echo -e "  ${MAGENTA}                  ORDER MATCHING                            ${NC}"
echo -e "  ${MAGENTA}============================================================${NC}"
echo ""
[ $new_tx -gt 0 ] && tx_color=$GREEN || tx_color=$YELLOW
echo -e "     New Transactions:    ${tx_color}$new_tx${NC}"
echo -e "     Total Transactions:  $final_tx"
echo ""

# Show recent transactions
transactions=$(get_transactions)
if [ ! -z "$transactions" ]; then
    echo -e "  ${YELLOW}RECENT MATCHED TRADES${NC}"
    echo -e "  ${GRAY}------------------------------------------------------------${NC}"
    
    # Get last 10 transactions
    echo "$transactions" | jq -r '.[-10:] | .[] | "\(.id)|\(.ticker)|\(.quantity)|\(.price)|\(.buyerName)|\(.sellerName)"' 2>/dev/null | while IFS='|' read -r id ticker qty price buyer seller; do
        echo -e "     ${GRAY}#$id${NC} ${WHITE}$ticker${NC} ${CYAN}$qty @ \$$price${NC} | ${GREEN}$buyer${NC} ${GRAY}<->${NC} ${RED}$seller${NC}"
    done
    
    total_count=$(echo "$transactions" | jq '. | length' 2>/dev/null)
    if [ "$total_count" -gt 10 ]; then
        remaining=$((total_count - 10))
        echo -e "     ${GRAY}... and $remaining more transactions${NC}"
    fi
else
    echo -e "     ${YELLOW}No transactions found (orders may not have matched)${NC}"
fi

echo ""
echo -e "  ${GREEN}============================================================${NC}"
echo ""

# Cleanup
rm -f "$results_file"
