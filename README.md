# MongoDB Benchmark with Apache Bench (ab)

This project benchmarks MongoDB query performance comparing **reference model** ($lookup) vs **embedded model** approaches using both direct MongoDB queries and Apache Bench HTTP load testing.

## Setup

1. **Install dependencies:**
   ```bash
   npm install
   ```

2. **Make sure MongoDB is running:**
   ```bash
   # Start MongoDB (if not already running)
   mongod
   ```

3. **Install Apache Bench (ab):**
   - **Windows:** Install via WSL or use alternatives like Apache HTTP Server
   - **Linux/macOS:** Usually included with Apache HTTP Server
   ```bash
   # Ubuntu/Debian
   sudo apt-get install apache2-utils
   
   # macOS
   brew install httpie  # Alternative: use httpie instead of ab
   ```

## Usage

### 1. Generate Test Data & Run Direct Benchmark
```bash
npm run benchmark
```
This creates test data and runs direct MongoDB query benchmarks.

### 2. Start HTTP Server
```bash
npm start
```
This starts an Express server on http://localhost:3000 with benchmark endpoints.

### 3. Run Apache Bench Tests
```bash
npm run ab-test
```
This runs comprehensive Apache Bench tests with various concurrency levels and request counts.

### 4. Analyze Results
```bash
bash analyze-results.sh
```
This analyzes and compares the ab test results.

## Available Endpoints

- `GET /health` - Health check
- `GET /api/appointments/lookup` - Full $lookup benchmark (all 10K records)
- `GET /api/appointments/embedded` - Full embedded benchmark (all 10K records)
- `GET /api/appointments/lookup/limited?limit=100` - Limited $lookup benchmark
- `GET /api/appointments/embedded/limited?limit=100` - Limited embedded benchmark

## Test Results

Results are saved in the `ab-results/` directory:
- Individual test files: `{test_type}_c{concurrency}_n{requests}_{timestamp}.txt`
- Summary report: `summary_{timestamp}.txt`
- Gnuplot data: `{test_type}_c{concurrency}_n{requests}_{timestamp}.gnuplot`

## Example Output

```
🏆 BEST PERFORMANCE COMPARISON

🥇 Highest RPS (Requests Per Second):
  245.67 RPS - embedded_limited_c10_n1000
  198.34 RPS - embedded_limited_c5_n500
  156.78 RPS - lookup_limited_c5_n500

📈 EMBEDDED vs LOOKUP COMPARISON
  📊 Lookup (avg):    127.45 RPS
  ⚡ Embedded (avg):  189.23 RPS
  🎯 Embedded is 1.48x faster than lookup
```

## Customization

### Modify Test Parameters

Edit `ab-benchmark.sh` to change:
- `CONCURRENCY_LEVELS`: Number of concurrent requests
- `REQUEST_COUNTS`: Total number of requests per test
- Test endpoints and parameters

### Add Custom Endpoints

Edit `server.js` to add new benchmark endpoints:
```javascript
app.get('/api/custom-test', async (req, res) => {
  // Your custom benchmark logic
});
```

## Tips for Accurate Benchmarking

1. **Warm up the server** - Run a few test requests before benchmarking
2. **Use consistent hardware** - Run tests on the same machine/environment
3. **Monitor resources** - Check CPU, memory, and disk usage during tests
4. **Multiple runs** - Run tests multiple times and average results
5. **Network factors** - Be aware of network latency in HTTP tests vs direct DB tests

## Troubleshooting

### Server won't start
- Check if MongoDB is running: `mongod --version`
- Verify MongoDB connection string in `server.js`
- Check if port 3000 is available

### ab command not found
- Install Apache HTTP Server tools
- On Windows, consider using WSL or alternatives like `curl` with timing

### High memory usage
- Reduce the number of test records (`N` in `benchmark.js`)
- Use limited endpoints for initial testing
- Adjust concurrency levels in `ab-benchmark.sh`

## Understanding the Results

- **RPS (Requests Per Second)**: Higher is better
- **Mean Time**: Lower is better  
- **Failed Requests**: Should be 0 for reliable tests
- **Embedded vs Lookup**: Shows the performance difference between the two MongoDB approaches