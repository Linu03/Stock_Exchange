#!/bin/bash
# Concurrency Test Script - Attempts to trigger race conditions
# Sends parallel requests to stress-test the matching engine

TOTAL_REQUESTS=${1:-50}
BASE_URL="http://localhost:8080/api"

# All orders for the SAME ticker at the SAME price to maximize conflicts
TICKER="RACE"
PRICE=100.00

# Color codes
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
GRAY='\033[0;90m'
WHITE='\033[1;37m'
NC='\033[0m' # No Color

TRADERS=("Trader1" "Trader2" "Trader3" "Trader4" "Trader5")

echo ""
echo -e "  ${RED}============================================================${NC}"
echo -e "  ${RED}       CONCURRENCY STRESS TEST                              ${NC}"
echo -e "  ${RED}============================================================${NC}"
echo ""
echo -e "  ${YELLOW}This test sends $TOTAL_REQUESTS parallel requests for the same ticker${NC}"
echo -e "  ${YELLOW}to try to trigger race conditions in the matching engine.${NC}"
echo ""
echo -e "  ${GRAY}All orders: $TICKER @ \$$PRICE (to maximize conflicts)${NC}"
echo ""

# Get initial state
echo -e "  ${GRAY}Getting initial state...${NC}"
initial_orders=$(curl -s "$BASE_URL/orders" 2>/dev/null | jq '. | length' 2>/dev/null || echo 0)
initial_tx=$(curl -s "$BASE_URL/transactions" 2>/dev/null | jq '. | length' 2>/dev/null || echo 0)

echo -e "  ${GRAY}Initial orders: $initial_orders${NC}"
echo -e "  ${GRAY}Initial transactions: $initial_tx${NC}"
echo ""

# Create temp file for results
results_file=$(mktemp)

# Function to send single order
send_order() {
    local num=$1
    local type=$2
    local trader=$3
    
    local body=$(cat <<EOF
{
    "type": "$type",
    "ticker": "$TICKER",
    "quantity": 100,
    "price": $PRICE,
    "traderName": "$trader"
}
EOF
)
    
    local start_time=$(date +%s%3N)
    local response=$(curl -s -w "\n%{http_code}" -X POST \
        -H "Content-Type: application/json" \
        -d "$body" \
        "$BASE_URL/orders" 2>/dev/null)
    local end_time=$(date +%s%3N)
    local time_ms=$((end_time - start_time))
    
    local http_code=$(echo "$response" | tail -n 1)
    local body_response=$(echo "$response" | head -n -1)
    
    if [ "$http_code" = "200" ] || [ "$http_code" = "201" ]; then
        local order_id=$(echo "$body_response" | grep -o '"id":[0-9]*' | grep -o '[0-9]*')
        echo "$num|SUCCESS|$order_id|$type|$time_ms"
    else
        echo "$num|FAILED|||"
    fi
}

echo -e "  ${CYAN}Sending $TOTAL_REQUESTS requests in parallel (using background jobs)...${NC}"
echo ""

overall_start=$(date +%s%3N)

# Send all requests in parallel
for ((i=1; i<=TOTAL_REQUESTS; i++)); do
    if [ $((i % 2)) -eq 0 ]; then
        type="BUY"
    else
        type="SELL"
    fi
    
    trader="${TRADERS[$(((i-1) % ${#TRADERS[@]}))]}"
    
    # Send order in background
    send_order $i "$type" "$trader" >> "$results_file" &
done

# Wait for all background jobs to complete
wait

overall_end=$(date +%s%3N)
total_time_ms=$((overall_end - overall_start))
total_time=$(awk "BEGIN {printf \"%.2f\", $total_time_ms/1000}")

# Sort results by number
sort -t'|' -k1 -n "$results_file" -o "$results_file"

# Show progress
while IFS='|' read -r num status order_id type time_ms; do
    if [ "$status" = "SUCCESS" ]; then
        if [ "$type" = "BUY" ]; then
            type_color=$GREEN
        else
            type_color=$RED
        fi
        echo -e "  ${WHITE}[$num]${NC} ${type_color}$type${NC} ${YELLOW}-> Order #$order_id${NC} ${GRAY}(${time_ms}ms)${NC}"
    else
        echo -e "  ${WHITE}[$num]${NC} ${RED}FAILED${NC}"
    fi
done < "$results_file"

# Analyze results
successful=$(grep -c "SUCCESS" "$results_file")
failed=$((TOTAL_REQUESTS - successful))

echo ""
echo -e "  ${GREEN}============================================================${NC}"
echo -e "  ${GREEN}                    RESULTS                                 ${NC}"
echo -e "  ${GREEN}============================================================${NC}"
echo ""
echo -e "  ${YELLOW}REQUESTS${NC}"
echo -e "  ${GRAY}------------------------------------------------------------${NC}"
echo -e "     Total sent:          $TOTAL_REQUESTS"
echo -e "     Successful:          ${GREEN}$successful${NC}"
[ $failed -gt 0 ] && failed_color=$RED || failed_color=$GREEN
echo -e "     Failed:              ${failed_color}$failed${NC}"
echo -e "     Total Time:          ${total_time}s"
echo ""

# Wait for matching to complete
echo -e "  ${GRAY}Waiting for matching engine...${NC}"
sleep 3

# Get final state
final_orders=$(curl -s "$BASE_URL/orders" 2>/dev/null)
final_transactions=$(curl -s "$BASE_URL/transactions" 2>/dev/null)

# Analyze orders for the test ticker
test_orders=$(echo "$final_orders" | jq "[.[] | select(.ticker == \"$TICKER\")]" 2>/dev/null)
buy_orders=$(echo "$test_orders" | jq '[.[] | select(.type == "BUY")]' 2>/dev/null)
sell_orders=$(echo "$test_orders" | jq '[.[] | select(.type == "SELL")]' 2>/dev/null)

total_buy_qty=$(echo "$buy_orders" | jq '[.[].quantity] | add // 0' 2>/dev/null)
total_sell_qty=$(echo "$sell_orders" | jq '[.[].quantity] | add // 0' 2>/dev/null)
remaining_buy_qty=$(echo "$buy_orders" | jq '[.[].remainingQuantity] | add // 0' 2>/dev/null)
remaining_sell_qty=$(echo "$sell_orders" | jq '[.[].remainingQuantity] | add // 0' 2>/dev/null)

filled_buy_qty=$((total_buy_qty - remaining_buy_qty))
filled_sell_qty=$((total_sell_qty - remaining_sell_qty))

# Get transactions for this ticker
test_transactions=$(echo "$final_transactions" | jq "[.[] | select(.ticker == \"$TICKER\")]" 2>/dev/null)
transaction_qty=$(echo "$test_transactions" | jq '[.[].quantity] | add // 0' 2>/dev/null)

buy_count=$(echo "$buy_orders" | jq '. | length' 2>/dev/null)
sell_count=$(echo "$sell_orders" | jq '. | length' 2>/dev/null)

echo -e "  ${YELLOW}ORDER ANALYSIS for $TICKER${NC}"
echo -e "  ${GRAY}------------------------------------------------------------${NC}"
echo -e "     BUY orders:          $buy_count (total qty: $total_buy_qty)"
echo -e "     SELL orders:         $sell_count (total qty: $total_sell_qty)"
echo ""
echo -e "     Filled BUY qty:      $filled_buy_qty"
echo -e "     Filled SELL qty:     $filled_sell_qty"
echo -e "     Transaction qty:     $transaction_qty"
echo ""

# Check for inconsistencies
echo -e "  ${YELLOW}CONSISTENCY CHECK${NC}"
echo -e "  ${GRAY}------------------------------------------------------------${NC}"

issues=()

# Check 1: Filled quantities should match
if [ "$filled_buy_qty" -ne "$filled_sell_qty" ]; then
    issues+=("BUY filled ($filled_buy_qty) != SELL filled ($filled_sell_qty)")
fi

# Check 2: Transaction quantity should match filled quantity
if [ "$transaction_qty" -ne "$filled_buy_qty" ] && [ "$filled_buy_qty" -gt 0 ]; then
    issues+=("Transaction qty ($transaction_qty) != Filled BUY qty ($filled_buy_qty)")
fi

# Check 3: No order should have negative remaining quantity
negative_remaining=$(echo "$test_orders" | jq '[.[] | select(.remainingQuantity < 0)] | length' 2>/dev/null)
if [ "$negative_remaining" -gt 0 ]; then
    issues+=("Found $negative_remaining orders with NEGATIVE remaining quantity!")
fi

# Check 4: Remaining quantity should not exceed original quantity
over_filled=$(echo "$test_orders" | jq '[.[] | select(.remainingQuantity > .quantity)] | length' 2>/dev/null)
if [ "$over_filled" -gt 0 ]; then
    issues+=("Found $over_filled orders with remaining > original quantity!")
fi

if [ ${#issues[@]} -eq 0 ]; then
    echo -e "     ${GREEN}ALL CHECKS PASSED${NC}"
    echo ""
    echo -e "     ${GREEN}No race conditions detected in this run.${NC}"
    echo -e "     ${GRAY}(Run multiple times with higher requests to stress-test)${NC}"
else
    echo -e "     ${RED}POTENTIAL RACE CONDITIONS DETECTED!${NC}"
    echo ""
    for issue in "${issues[@]}"; do
        echo -e "     ${RED}- $issue${NC}"
    done
fi

echo ""
echo -e "  ${GREEN}============================================================${NC}"
echo ""

# Cleanup
rm -f "$results_file"
