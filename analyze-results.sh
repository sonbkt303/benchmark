#!/bin/bash

# Results Analysis Script
# This script helps analyze and compare ab benchmark results

RESULTS_DIR="ab-results"

if [ ! -d "$RESULTS_DIR" ]; then
    echo "❌ Results directory not found. Run ab-benchmark.sh first."
    exit 1
fi

echo "📊 Apache Bench Results Analysis"
echo "================================"
echo ""

# Find the latest timestamp
LATEST_TIMESTAMP=$(ls $RESULTS_DIR/*.txt 2>/dev/null | grep -o '[0-9]\{8\}_[0-9]\{6\}' | sort | tail -1)

if [ -z "$LATEST_TIMESTAMP" ]; then
    echo "❌ No benchmark results found."
    exit 1
fi

echo "📅 Latest benchmark: $LATEST_TIMESTAMP"
echo ""

# Function to extract and display metrics
analyze_results() {
    local pattern=$1
    local description=$2
    
    echo "=== $description ==="
    echo ""
    
    local files=$(ls $RESULTS_DIR/*${pattern}*${LATEST_TIMESTAMP}.txt 2>/dev/null)
    
    if [ -z "$files" ]; then
        echo "No results found for $pattern"
        return
    fi
    
    printf "%-20s %-10s %-15s %-12s %-10s\n" "Test" "Requests" "Concurrency" "RPS" "Mean(ms)"
    printf "%-20s %-10s %-15s %-12s %-10s\n" "----" "--------" "-----------" "---" "--------"
    
    for file in $files; do
        local test_name=$(basename $file | cut -d'_' -f1-2)
        local concurrency=$(basename $file | grep -o 'c[0-9]\+' | sed 's/c//')
        local requests=$(basename $file | grep -o 'n[0-9]\+' | sed 's/n//')
        local rps=$(grep "Requests per second" "$file" | awk '{print $4}' | head -1)
        local mean_time=$(grep "Time per request" "$file" | head -1 | awk '{print $4}')
        
        printf "%-20s %-10s %-15s %-12s %-10s\n" "$test_name" "$requests" "$concurrency" "$rps" "$mean_time"
    done
    echo ""
}

# Analyze different test types
analyze_results "lookup_limited" "🔍 LOOKUP LIMITED (100 records)"
analyze_results "embedded_limited" "⚡ EMBEDDED LIMITED (100 records)"
analyze_results "lookup_full" "🔍 LOOKUP FULL DATASET"
analyze_results "embedded_full" "⚡ EMBEDDED FULL DATASET"

# Best performance comparison
echo "=== 🏆 BEST PERFORMANCE COMPARISON ==="
echo ""

echo "🥇 Highest RPS (Requests Per Second):"
grep -h "Requests per second" $RESULTS_DIR/*${LATEST_TIMESTAMP}.txt | \
grep -v "health" | \
sort -k4 -nr | head -5 | \
while IFS= read -r line; do
    rps=$(echo "$line" | awk '{print $4}')
    file=$(grep -l "$line" $RESULTS_DIR/*${LATEST_TIMESTAMP}.txt)
    test_info=$(basename "$file" | sed 's/_[0-9]\{8\}_[0-9]\{6\}\.txt//')
    echo "  $rps RPS - $test_info"
done
echo ""

echo "⚡ Fastest Response Time:"
grep -h "Time per request" $RESULTS_DIR/*${LATEST_TIMESTAMP}.txt | \
head -1000 | \
grep -v "health" | \
sort -k4 -n | head -5 | \
while IFS= read -r line; do
    time=$(echo "$line" | awk '{print $4}')
    file=$(grep -l "$line" $RESULTS_DIR/*${LATEST_TIMESTAMP}.txt)
    test_info=$(basename "$file" | sed 's/_[0-9]\{8\}_[0-9]\{6\}\.txt//')
    echo "  ${time}ms - $test_info"
done
echo ""

# Embedded vs Lookup comparison
echo "=== 📈 EMBEDDED vs LOOKUP COMPARISON ==="
echo ""

echo "Average performance (limited dataset):"
lookup_avg=$(grep -h "Requests per second" $RESULTS_DIR/lookup_limited*${LATEST_TIMESTAMP}.txt | awk '{sum+=$4; count++} END {if(count>0) print sum/count; else print 0}')
embedded_avg=$(grep -h "Requests per second" $RESULTS_DIR/embedded_limited*${LATEST_TIMESTAMP}.txt | awk '{sum+=$4; count++} END {if(count>0) print sum/count; else print 0}')

echo "  📊 Lookup (avg):    ${lookup_avg} RPS"
echo "  ⚡ Embedded (avg):  ${embedded_avg} RPS"

if [ $(echo "$embedded_avg > $lookup_avg" | bc -l 2>/dev/null || echo "0") = "1" ]; then
    improvement=$(echo "scale=2; $embedded_avg / $lookup_avg" | bc -l 2>/dev/null || echo "1")
    echo "  🎯 Embedded is ${improvement}x faster than lookup"
else
    improvement=$(echo "scale=2; $lookup_avg / $embedded_avg" | bc -l 2>/dev/null || echo "1")
    echo "  🎯 Lookup is ${improvement}x faster than embedded"
fi
echo ""

echo "📁 Detailed results available in: $RESULTS_DIR/"
echo "📄 Summary report: $RESULTS_DIR/summary_${LATEST_TIMESTAMP}.txt"