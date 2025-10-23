import { MongoClient, ObjectId } from "mongodb";

const uri = "mongodb://localhost:27017"; // đổi nếu bạn dùng URI khác
const dbName = "benchmark_test";
const N = 10000; // số lượng appointments test

async function main() {
  const client = new MongoClient(uri);
  await client.connect();
  const db = client.db(dbName);

  const doctors = db.collection("doctors");
  const appointmentsRef = db.collection("appointments_ref");
  const appointmentsEmbed = db.collection("appointments_embed");

  // Xoá data cũ
  // await doctors.deleteMany({});
  // await appointmentsRef.deleteMany({});
  // await appointmentsEmbed.deleteMany({});

  // console.log("🔧 Generating test data...");

  // // 1️⃣ Insert doctors
  // const doctorDocs = Array.from({ length: 100 }).map((_, i) => ({
  //   _id: new ObjectId(),
  //   name: `Dr. ${i}`,
  //   email: `dr${i}@hospital.com`,
  //   phone: `090${i.toString().padStart(7, "0")}`,
  //   specialty: "General",
  // }));
  // await doctors.insertMany(doctorDocs);

  // 2️⃣ Insert appointments
  // const appointmentsRefDocs = [];
  // const appointmentsEmbedDocs = [];
  // for (let i = 0; i < N; i++) {
  //   const doctor = doctorDocs[Math.floor(Math.random() * doctorDocs.length)];
  //   const appointment = {
  //     patientName: `Patient ${i}`,
  //     appointmentDate: new Date(),
  //     doctorId: doctor._id,
  //   };
  //   const appointmentEmbed = {
  //     ...appointment,
  //     doctorName: doctor.name,
  //     doctorEmail: doctor.email,
  //     doctorPhone: doctor.phone,
  //   };
  //   appointmentsRefDocs.push(appointment);
  //   appointmentsEmbedDocs.push(appointmentEmbed);
  // }
  // await appointmentsRef.insertMany(appointmentsRefDocs);
  // await appointmentsEmbed.insertMany(appointmentsEmbedDocs);

  console.log("✅ Test data created.");

  // 3️⃣ Benchmark reference model
  console.log("\n⏱️ Benchmark: $lookup (reference model)...");
  const startRef = Date.now();
  await appointmentsRef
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
  const timeRef = Date.now() - startRef;
  console.log(`$lookup query took: ${timeRef} ms`);

  // 4️⃣ Benchmark embedded model
  console.log("\n⏱️ Benchmark: embedded snapshot model...");
  const startEmbed = Date.now();
  await appointmentsEmbed
    .find({}, { projection: { doctorName: 1, patientName: 1 } })
    .toArray();
  const timeEmbed = Date.now() - startEmbed;
  console.log(`Embedded query took: ${timeEmbed} ms`);

  // 5️⃣ Summary
  console.log("\n📊 RESULT SUMMARY:");
  console.log(`$lookup: ${timeRef} ms`);
  console.log(`Embedded: ${timeEmbed} ms`);
  console.log(
    `⚡ Embedded is approximately ${(timeRef / timeEmbed).toFixed(1)}× faster!`
  );

  await client.close();
}

main().catch(console.error);
