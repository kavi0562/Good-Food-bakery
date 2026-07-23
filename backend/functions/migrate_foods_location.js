/**
 * One-time migration script:
 * Sets location = 'jbiet' on all food documents that don't have a location field.
 *
 * Run with:
 *   node migrate_foods_location.js
 */

const admin = require('firebase-admin');
const serviceAccount = require('./serviceAccountKey.json');

admin.initializeApp({
  credential: admin.credential.cert(serviceAccount),
});

const db = admin.firestore();

async function migrateFoods() {
  console.log('🔍 Fetching all foods from Firestore...');
  const snapshot = await db.collection('foods').get();

  if (snapshot.empty) {
    console.log('❌ No foods found in Firestore.');
    return;
  }

  const batch = db.batch();
  let updateCount = 0;
  let skipCount = 0;

  snapshot.forEach((doc) => {
    const data = doc.data();
    if (!data.location) {
      // No location field — assign to JBIET
      batch.update(doc.ref, { location: 'jbiet' });
      console.log(`  ✅ Will update: "${data.name}" → location = 'jbiet'`);
      updateCount++;
    } else {
      console.log(`  ⏭️  Skipping: "${data.name}" (already has location: '${data.location}')`);
      skipCount++;
    }
  });

  if (updateCount === 0) {
    console.log('\n✅ All foods already have a location. Nothing to update.');
    return;
  }

  console.log(`\n📝 Committing batch update for ${updateCount} foods...`);
  await batch.commit();
  console.log(`\n🎉 Done!`);
  console.log(`   ✅ Updated: ${updateCount} foods → location = 'jbiet'`);
  console.log(`   ⏭️  Skipped: ${skipCount} foods (already had location)`);
}

migrateFoods().catch((err) => {
  console.error('❌ Migration failed:', err);
  process.exit(1);
});
