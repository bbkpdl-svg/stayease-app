// Seeds the same hotels/rooms the Flutter app ships with, plus an admin account. Safe to re-run.
const bcrypt = require('bcryptjs');
const { pool } = require('../src/db');

const hotels = [
  ['sofitel', 'Canary Riverside Plaza', 'Canary Wharf', 4.8, 275],
  ['rosewood', 'The Soho Hotel', 'Soho', 4.6, 198],
  ['bale', 'InterContinental London - The O2', 'North Greenwich (O2)', 4.7, 312],
  ['raffles', 'The Londoner', 'Oxford Circus', 4.9, 420],
  ['larose', 'Hyatt Regency', 'Liverpool Street', 4.5, 141],
];

// id, hotel, title, type, price, rating, reviews, maxGuests, units, amenities, description
const rooms = [
  ['sof-twin', 'sofitel', 'Twin Room', 'Double Room', 190, 4.5, 10, 2, 3, ['Twin Bed', 'Wifi', 'Parking', 'Pool', 'Breakfast'],
    'A bright, quiet twin room with two plush beds, blackout curtains and a work desk by the window. Ideal for friends or colleagues travelling together, with the Thames Path and the Jubilee line a short walk away.'],
  ['sof-suite', 'sofitel', 'Luxury Suite', 'Suite', 380, 4.9, 86, 3, 1, ['King Bed', 'Wifi', 'Spa', 'Bathtub', 'Bar', 'Pool'],
    'Our signature suite pairs a separate lounge with a deep soaking tub and floor-to-ceiling views of the Canary Wharf skyline. Complimentary evening drinks are served in the club lounge.'],
  ['rose-sup', 'rosewood', 'Superior Room', 'Double Room', 160, 4.6, 54, 2, 3, ['Queen Bed', 'Wifi', 'Air con', 'TV', 'Breakfast'],
    'A warm, light-filled room with a queen bed, solid-wood furniture and French doors that open onto a quiet Soho courtyard. Breakfast is included.'],
  ['rose-single', 'rosewood', 'Cozy Single', 'Single Room', 95, 4.4, 33, 1, 3, ['Queen Bed', 'Wifi', 'Air con', 'TV'],
    'A compact, well-designed room for solo travellers with a comfortable bed, fast wifi and a rainfall shower, moments from Soho\'s theatres and restaurants.'],
  ['bale-fam', 'bale', 'Garden Family Room', 'Family Room', 240, 4.7, 121, 4, 3, ['Twin Bed', 'King Bed', 'Wifi', 'Pool', 'Kitchen', 'Parking'],
    "Two bedrooms around a leafy garden terrace, with a kids' corner, a kitchenette and an indoor pool, minutes from the O2 and the cable car across the Thames."],
  ['bale-pool', 'bale', 'Pool View Suite', 'Suite', 320, 4.8, 77, 2, 3, ['King Bed', 'Wifi', 'Pool', 'Balcony', 'Spa', 'Air con'],
    'Wake up to sunrise over the Thames from a private balcony, with the O2 right on your doorstep. The suite includes a daybed, a double vanity and an in-room tea and coffee station.'],
  ['raf-grand', 'raffles', 'Grand Deluxe', 'Double Room', 290, 4.9, 203, 2, 2, ['King Bed', 'Wifi', 'Bathtub', 'Bar', 'Gym', 'Breakfast'],
    'Regency elegance with modern comfort: high ceilings, a marble bathroom and a turn-down service, steps from Oxford Street and Regent Street. Afternoon tea is included for every stay.'],
  ['raf-single', 'raffles', 'Heritage Single', 'Single Room', 175, 4.7, 61, 1, 3, ['Queen Bed', 'Wifi', 'Air con', 'Gym'],
    'A calm single room decorated in classic oak and linen, with a writing desk and a view over the heritage courtyard.'],
  ['larose-fam', 'larose', 'Riverside Family Room', 'Family Room', 130, 4.5, 40, 4, 3, ['Twin Bed', 'Queen Bed', 'Wifi', 'Parking', 'Balcony'],
    'Spacious and relaxed, with a balcony overlooking the City, one queen bed and two twin beds. Walking tours of Spitalfields and Brick Lane can be arranged at reception.'],
  ['larose-single', 'larose', 'Studio Single', 'Single Room', 70, 4.3, 27, 1, 3, ['Queen Bed', 'Wifi', 'Air con', 'TV'],
    'A simple, sunny studio a few steps from Old Spitalfields Market. Great value for short stays near Liverpool Street station.'],
];

// Unsplash photos chosen to match each room's tier. Keep in sync with lib/models.dart (roomPhotos).
const roomPhotos = {
  'sof-suite': ['photo-1616594039964-ae9021a400a0', 'photo-1598928506311-c55ded91a20c', 'photo-1507652313519-d4e9174996dd'],
  'bale-pool': ['photo-1578683010236-d716f9a3f461', 'photo-1564501049412-61c2a3083791', 'photo-1620626011761-996317b8d101'],
  'raf-grand': ['photo-1505693416388-ac5ce068fe85', 'photo-1559599238-308793637427', 'photo-1584622650111-993a426fbf0a'],
  'raf-single': ['photo-1592229505726-ca121723b8ef', 'photo-1566665797739-1674de7a421a', 'photo-1586023492125-27b2c045efd7'],
  'rose-sup': ['photo-1590490360182-c33d57733427', 'photo-1591088398332-8a7791972843', 'photo-1595515106969-1ce29566ff1c'],
  'sof-twin': ['photo-1595576508898-0ad5c879a061', 'photo-1631049552057-403cdb8f0658', 'photo-1552321554-5fefe8c9ef14'],
  'rose-single': ['photo-1522771739844-6a9f6d5f14af', 'photo-1576354302919-96748cb8299e', 'photo-1586105251261-72a756497a11'],
  'larose-single': ['photo-1609766857041-ed402ea8069a', 'photo-1556020685-ae41abfc9365', 'photo-1513694203232-719a280e022f'],
  'bale-fam': ['photo-1560185893-a55cbc8c57e8', 'photo-1560185007-cde436f6a4d0', 'photo-1618221195710-dd6b41faaea6'],
  'larose-fam': ['photo-1568495248636-6432b97bd949', 'photo-1560448204-e02f11c3d0e2', 'photo-1600210492486-724fe5c67fb0'],
};

(async () => {
  for (const h of hotels) {
    await pool.query(
      `INSERT INTO hotels (id, name, city, rating, reviews) VALUES ($1,$2,$3,$4,$5)
       ON CONFLICT (id) DO UPDATE SET name=EXCLUDED.name, city=EXCLUDED.city, rating=EXCLUDED.rating, reviews=EXCLUDED.reviews`, h);
  }
  for (const [id, hotel, title, type, price, rating, reviews, maxGuests, units, amenities, description] of rooms) {
    const images = (roomPhotos[id] || roomPhotos['sof-twin'])
      .map((p) => `https://images.unsplash.com/${p}?w=1200&q=80&auto=format&fit=crop`);
    await pool.query(
      `INSERT INTO rooms (id, hotel_id, title, type, price, rating, reviews, max_guests, units, amenities, description, images)
       VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12)
       ON CONFLICT (id) DO UPDATE SET hotel_id=EXCLUDED.hotel_id, title=EXCLUDED.title, type=EXCLUDED.type, price=EXCLUDED.price,
         rating=EXCLUDED.rating, reviews=EXCLUDED.reviews, max_guests=EXCLUDED.max_guests, units=EXCLUDED.units,
         amenities=EXCLUDED.amenities, description=EXCLUDED.description, images=EXCLUDED.images`,
      [id, hotel, title, type, price, rating, reviews, maxGuests, units, amenities, description, images]);
  }

  const email = (process.env.ADMIN_EMAIL || 'admin@stayease.test').toLowerCase();
  const password = process.env.ADMIN_PASSWORD || 'ChangeMe123!';
  await pool.query(
    `INSERT INTO users (name, email, password_hash, role) VALUES ('Admin', $1, $2, 'admin')
     ON CONFLICT (email) DO NOTHING`, [email, await bcrypt.hash(password, 10)]);

  console.log(`Seeded ${hotels.length} hotels, ${rooms.length} rooms. Admin: ${email}`);
  await pool.end();
})().catch((e) => { console.error(e); process.exit(1); });
