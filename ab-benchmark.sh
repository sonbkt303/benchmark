#!/bin/bash

# Apache Bench (ab) Benchmark Script for MongoDB Query Performance
# Make sure the server is running: npm start

BASE_URL="http://localhost:3000"
RESULTS_DIR="ab-results"
TIMESTAMP=$(date +"%Y%m%d_%H%M%S")

# Create results directory
mkdir -p $RESULTS_DIR

echo "🔥 Starting Apache Bench (ab) Benchmark Tests"
echo "📅 Timestamp: $TIMESTAMP"
echo "🌐 Base URL: $BASE_URL"
echo ""

# Check if server is running
echo "🔍 Checking if server is running..."
if ! curl -s "$BASE_URL/health" > /dev/null; then
    echo "❌ Server is not running at $BASE_URL"
    echo "Please start the server first: npm start"
    exit 1
fi
echo "✅ Server is running"
echo ""

# Test parametersrequest 
CONCURRENCY_LEVELS=(1 2 3)
REQUEST_COUNTS=(5 10 15)

# Function to run ab test
run_ab_test() {
    local endpoint=$1
    local concurrency=$2
    local requests=$3
    local test_name=$4
    
    echo "🚀 Testing: $test_name"
    echo "   Endpoint: $endpoint"
    echo "   Requests: $requests, Concurrency: $concurrency"
    
    local output_file="$RESULTS_DIR/${test_name}_c${concurrency}_n${requests}_${TIMESTAMP}.txt"
    
    ab -c $concurrency -n $requests -g "$RESULTS_DIR/${test_name}_c${concurrency}_n${requests}_${TIMESTAMP}.gnuplot" "$BASE_URL$endpoint" > "$output_file" 2>&1
    
    if [ $? -eq 0 ]; then
        # Extract key metrics
        local rps=$(grep "Requests per second" "$output_file" | awk '{print $4}')
        local mean_time=$(grep "Time per request" "$output_file" | head -1 | awk '{print $4}')
        local failed=$(grep "Failed requests" "$output_file" | awk '{print $3}')
        
        echo "   ⚡ Requests/sec: $rps"
        echo "   ⏱️  Mean time: ${mean_time}ms"
        echo "   ❌ Failed: $failed"
        echo "   📄 Full results: $output_file"
    else
        echo "   ❌ Test failed - check $output_file for details"
    fi
    echo ""
}

# Health check test
echo "=== HEALTH CHECK TEST ==="
run_ab_test "/health" 2 20 "health_check"

# Limited results tests (lighter load)
echo "=== LIMITED RESULTS TESTS (100 records) ==="
for concurrency in "${CONCURRENCY_LEVELS[@]}"; do
    for requests in "${REQUEST_COUNTS[@]}"; do
        run_ab_test "/api/appointments/lookup/limited?limit=100" $concurrency $requests "lookup_limited"
        run_ab_test "/api/appointments/embedded/limited?limit=100" $concurrency $requests "embedded_limited"
        run_ab_test "/api/appointments/map-doctors/limited?limit=100" $concurrency $requests "map_doctors_limited"
    done
done

# Full dataset tests (heavier load)
echo "=== FULL DATASET TESTS (all records) ==="
echo "⚠️  Warning: These tests will process all $N records and may take longer"

# Start with lighter tests for full dataset
LIGHT_CONCURRENCY=(1 2 3)
LIGHT_REQUESTS=(5 10 15)

for concurrency in "${LIGHT_CONCURRENCY[@]}"; do
    for requests in "${LIGHT_REQUESTS[@]}"; do
        run_ab_test "/api/appointments/lookup" $concurrency $requests "lookup_full"
        run_ab_test "/api/appointments/embedded" $concurrency $requests "embedded_full"
        run_ab_test "/api/appointments/map-doctors" $concurrency $requests "map_doctors_full"
    done
done

# Generate summary report
SUMMARY_FILE="$RESULTS_DIR/summary_${TIMESTAMP}.txt"
echo "📊 BENCHMARK SUMMARY - $TIMESTAMP" > $SUMMARY_FILE
echo "=================================" >> $SUMMARY_FILE
echo "" >> $SUMMARY_FILE

echo "🔍 Analyzing results..."
echo "Top performing configurations:" >> $SUMMARY_FILE
echo "" >> $SUMMARY_FILE

# Find best RPS for each test type
for test_type in "lookup_limited" "embedded_limited" "map_doctors_limited" "lookup_full" "embedded_full" "map_doctors_full"; do
    echo "Best $test_type results:" >> $SUMMARY_FILE
    grep -h "Requests per second" $RESULTS_DIR/${test_type}_*_${TIMESTAMP}.txt | \
    sort -k4 -nr | head -3 | \
    while read line; do
        echo "  $line" >> $SUMMARY_FILE
    done
    echo "" >> $SUMMARY_FILE
done

echo "✅ Benchmark completed!"
echo "📁 Results saved in: $RESULTS_DIR/"
echo "📋 Summary report: $SUMMARY_FILE"
echo ""
echo "📈 To view detailed results:"
echo "   cat $SUMMARY_FILE"
echo ""
echo "🎯 Quick comparison:"
echo "   grep 'Requests per second' $RESULTS_DIR/*_${TIMESTAMP}.txt | sort -k4 -nr | head -10"