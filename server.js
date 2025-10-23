import express from 'express';
import { MongoClient } from 'mongodb';

const app = express();
const port = 3000;
const uri = "mongodb://localhost:27017";
const dbName = "benchmark_test";

let db;

// Initialize database connection
async function initDB() {
  const client = new MongoClient(uri);
  await client.connect();
  db = client.db(dbName);
  console.log('✅ Connected to MongoDB');
}

// Benchmark endpoint using $lookup (reference model)
app.get('/api/appointments/lookup', async (req, res) => {
  try {
    const start = Date.now();
    const results = await db.collection('appointments_ref')
      .aggregate([
        {
          $lookup: {
            from: "doctors",
            localField: "doctorId",
            foreignField: "_id",
            as: "doctor",
          },
        },
        { $unwind: "$doctor" },
        { $project: { patientName: 1, doctorName: "$doctor.name" } },
      ])
      .toArray();
    
    const duration = Date.now() - start;
    
    res.json({
      method: 'lookup',
      duration: duration,
      count: results.length,
      // results: results.slice(0, 10) // Return first 10 for verification
    });
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

// Benchmark endpoint using embedded model
app.get('/api/appointments/embedded', async (req, res) => {
  try {
    const start = Date.now();
    const results = await db.collection('appointments_embed')
      .find({}, { projection: { doctorName: 1, patientName: 1 } })
      .toArray();
    
    const duration = Date.now() - start;
    
    res.json({
      method: 'embedded',
      duration: duration,
      count: results.length,
      // results: results.slice(0, 10) // Return first 10 for verification
    });
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

// Health check endpoint
app.get('/health', (req, res) => {
  res.json({ status: 'OK', timestamp: new Date().toISOString() });
});

// Limited results endpoints for lighter testing
app.get('/api/appointments/lookup/limited', async (req, res) => {
  try {
    const limit = parseInt(req.query.limit) || 100;
    const start = Date.now();
    const results = await db.collection('appointments_ref')
      .aggregate([
        {
          $lookup: {
            from: "doctors",
            localField: "doctorId",
            foreignField: "_id",
            as: "doctor",
          },
        },
        { $unwind: "$doctor" },
        { $project: { patientName: 1, doctorName: "$doctor.name" } },
        { $limit: limit }
      ])
      .toArray();
    
    const duration = Date.now() - start;
    
    res.json({
      method: 'lookup_limited',
      duration: duration,
      count: results.length,
      limit: limit
    });
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

app.get('/api/appointments/embedded/limited', async (req, res) => {
  try {
    const limit = parseInt(req.query.limit) || 100;
    const start = Date.now();
    const results = await db.collection('appointments_embed')
      .find({}, { projection: { doctorName: 1, patientName: 1 } })
      .limit(limit)
      .toArray();
    
    const duration = Date.now() - start;
    
    res.json({
      method: 'embedded_limited',
      duration: duration,
      count: results.length,
      limit: limit
    });
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

app.get('/api/appointments/map-doctors', async (req, res) => {
  try {
    const start = Date.now();
    // Get all doctors
    const allDoctors = await db.collection('doctors').find({}).toArray();
    // Filter doctors (example: only those with even index)
    const filteredDoctors = allDoctors.filter((_, i) => i % 2 === 0);
    // Get all appointments (no limit)
    const appointments = await db.collection('appointments_ref').find({}).toArray();
    // Map appointments to doctor info (in app logic)
    const mapped = appointments.map(appt => {
      const doctor = filteredDoctors.find(d => String(d._id) === String(appt.doctorId));
      return {
        patientName: appt.patientName,
        doctorName: doctor ? doctor.name : null,
        doctorEmail: doctor ? doctor.email : null,
        doctorPhone: doctor ? doctor.phone : null
      };
    });
    const duration = Date.now() - start;
    res.json({
      method: 'map_doctors',
      duration,
      count: mapped.length,
      filteredDoctors: filteredDoctors.length,
      results: mapped
    });
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

app.get('/api/appointments/map-doctors/limited', async (req, res) => {
  try {
    const limit = parseInt(req.query.limit) || 100;
    const start = Date.now();
    // Get all doctors
    const allDoctors = await db.collection('doctors').find({}).toArray();
    // Filter doctors (example: only those with even index)
    const filteredDoctors = allDoctors.filter((_, i) => i % 2 === 0);
    // Get limited appointments
    const appointments = await db.collection('appointments_ref').find({}).limit(limit).toArray();
    // Map appointments to doctor info (in app logic)
    const mapped = appointments.map(appt => {
      const doctor = filteredDoctors.find(d => String(d._id) === String(appt.doctorId));
      return {
        patientName: appt.patientName,
        doctorName: doctor ? doctor.name : null,
        doctorEmail: doctor ? doctor.email : null,
        doctorPhone: doctor ? doctor.phone : null
      };
    });
    const duration = Date.now() - start;
    res.json({
      method: 'map_doctors_limited',
      duration,
      count: mapped.length,
      limit,
      filteredDoctors: filteredDoctors.length,
      results: mapped
    });
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

// Start server
async function startServer() {
  try {
    await initDB();
    app.listen(port, () => {
      console.log(`🚀 Benchmark server running at http://localhost:${port}`);
      console.log('📊 Available endpoints:');
      console.log('  GET /health - Health check');
      console.log('  GET /api/appointments/lookup - Full $lookup benchmark');
      console.log('  GET /api/appointments/embedded - Full embedded benchmark');
      console.log('  GET /api/appointments/lookup/limited?limit=100 - Limited $lookup benchmark');
      console.log('  GET /api/appointments/embedded/limited?limit=100 - Limited embedded benchmark');
      console.log('  GET /api/appointments/map-doctors?limit=100 - Map doctors to appointments benchmark');
      console.log('  GET /api/appointments/map-doctors/limited?limit=100 - Limited map doctors to appointments benchmark');
    });
  } catch (error) {
    console.error('❌ Failed to start server:', error);
    process.exit(1);
  }
}

startServer();