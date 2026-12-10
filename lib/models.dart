import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api.dart';
import 'dates.dart';

class Hotel {
  const Hotel(this.id, this.name, this.city, this.rating, this.reviews);
  final String id, name, city;
  final double rating;
  final int reviews;

  factory Hotel.fromJson(Map<String, dynamic> j) => Hotel(
        j['id'] as String,
        j['name'] as String,
        j['city'] as String,
        (j['rating'] as num).toDouble(),
        (j['reviews'] as num).toInt(),
      );

  // Thumbnail used in the Nearby list: the hotel's first room photo.
  String get image => rooms.isNotEmpty ? rooms.first.images.first : unsplash(roomPhotos['sof-twin']!.first);
  List<Room> get rooms => allRooms.where((r) => r.hotel.id == id).toList();
}

class Room {
  const Room({
    required this.id,
    required this.hotel,
    required this.title,
    required this.type,
    required this.price,
    required this.rating,
    required this.reviews,
    required this.maxGuests,
    required this.amenities,
    required this.description,
    this.imageUrls,
  });
  final String id, title, type, description;
  final Hotel hotel;
  final double price, rating;
  final int reviews, maxGuests;
  final List<String> amenities;
  final List<String>? imageUrls;

  String get city => hotel.city;
  List<String> get images =>
      (imageUrls != null && imageUrls!.isNotEmpty) ? imageUrls! : [for (final p in roomPhotos[id] ?? roomPhotos['sof-twin']!) unsplash(p)];

  factory Room.fromJson(Map<String, dynamic> j, Map<String, Hotel> hotelsById) {
    final h = j['hotel'] as Map<String, dynamic>;
    return Room(
      id: j['id'] as String,
      hotel: hotelsById[h['id']] ?? Hotel(h['id'] as String, h['name'] as String, h['city'] as String, 0, 0),
      title: j['title'] as String,
      type: j['type'] as String,
      price: (j['price'] as num).toDouble(),
      rating: (j['rating'] as num).toDouble(),
      reviews: (j['reviews'] as num).toInt(),
      maxGuests: (j['maxGuests'] as num).toInt(),
      amenities: List<String>.from(j['amenities'] as List),
      description: j['description'] as String,
      imageUrls: List<String>.from(j['images'] as List),
    );
  }
}

const roomTypes = ['Single Room', 'Double Room', 'Family Room', 'Suite'];

String unsplash(String photoId) => 'https://images.unsplash.com/$photoId?w=1200&q=80&auto=format&fit=crop';

/// Unsplash photos chosen to match each room's tier. Keep in sync with backend/scripts/seed.js.
const roomPhotos = <String, List<String>>{
  // Suites: upscale, minimalist, statement bathrooms
  'sof-suite': ['photo-1616594039964-ae9021a400a0', 'photo-1598928506311-c55ded91a20c', 'photo-1507652313519-d4e9174996dd'],
  'bale-pool': ['photo-1578683010236-d716f9a3f461', 'photo-1564501049412-61c2a3083791', 'photo-1620626011761-996317b8d101'],
  // Deluxe / heritage: classic, tufted, warm wood
  'raf-grand': ['photo-1505693416388-ac5ce068fe85', 'photo-1559599238-308793637427', 'photo-1584622650111-993a426fbf0a'],
  'raf-single': ['photo-1592229505726-ca121723b8ef', 'photo-1566665797739-1674de7a421a', 'photo-1586023492125-27b2c045efd7'],
  // Standard doubles: compact, modern
  'rose-sup': ['photo-1590490360182-c33d57733427', 'photo-1591088398332-8a7791972843', 'photo-1595515106969-1ce29566ff1c'],
  'sof-twin': ['photo-1595576508898-0ad5c879a061', 'photo-1631049552057-403cdb8f0658', 'photo-1552321554-5fefe8c9ef14'],
  // Singles: small and simple
  'rose-single': ['photo-1522771739844-6a9f6d5f14af', 'photo-1576354302919-96748cb8299e', 'photo-1586105251261-72a756497a11'],
  'larose-single': ['photo-1609766857041-ed402ea8069a', 'photo-1556020685-ae41abfc9365', 'photo-1513694203232-719a280e022f'],
  // Family rooms: space to spread out, living/dining areas
  'bale-fam': ['photo-1560185893-a55cbc8c57e8', 'photo-1560185007-cde436f6a4d0', 'photo-1618221195710-dd6b41faaea6'],
  'larose-fam': ['photo-1568495248636-6432b97bd949', 'photo-1560448204-e02f11c3d0e2', 'photo-1600210492486-724fe5c67fb0'],
};

const sampleHotels = <Hotel>[
  Hotel('sofitel', 'Canary Riverside Plaza', 'Canary Wharf', 4.8, 275),
  Hotel('rosewood', 'The Soho Hotel', 'Soho', 4.6, 198),
  Hotel('bale', 'InterContinental London - The O2', 'North Greenwich (O2)', 4.7, 312),
  Hotel('raffles', 'The Londoner', 'Oxford Circus', 4.9, 420),
  Hotel('larose', 'Hyatt Regency', 'Liverpool Street', 4.5, 141),
];

Room _room(String id, int h, String title, String type, double price, double rating, int reviews, int guests, List<String> amenities,
        String desc) =>
    Room(
      id: id,
      hotel: sampleHotels[h],
      title: title,
      type: type,
      price: price,
      rating: rating,
      reviews: reviews,
      maxGuests: guests,
      amenities: amenities,
      description: desc,
    );

final sampleRooms = <Room>[
  _room('sof-twin', 0, 'Twin Room', 'Double Room', 190, 4.5, 10, 2, ['Twin Bed', 'Wifi', 'Parking', 'Pool', 'Breakfast'],
      'A bright, quiet twin room with two plush beds, blackout curtains and a work desk by the window. Ideal for friends or colleagues travelling together, with the Thames Path and the Jubilee line a short walk away.'),
  _room('sof-suite', 0, 'Luxury Suite', 'Suite', 380, 4.9, 86, 3, ['King Bed', 'Wifi', 'Spa', 'Bathtub', 'Bar', 'Pool'],
      'Our signature suite pairs a separate lounge with a deep soaking tub and floor-to-ceiling views of the Canary Wharf skyline. Complimentary evening drinks are served in the club lounge.'),
  _room('rose-sup', 1, 'Superior Room', 'Double Room', 160, 4.6, 54, 2, ['Queen Bed', 'Wifi', 'Air con', 'TV', 'Breakfast'],
      'A warm, light-filled room with a queen bed, solid-wood furniture and French doors that open onto a quiet Soho courtyard. Breakfast is included.'),
  _room('rose-single', 1, 'Cozy Single', 'Single Room', 95, 4.4, 33, 1, ['Queen Bed', 'Wifi', 'Air con', 'TV'],
      'A compact, well-designed room for solo travellers with a comfortable bed, fast wifi and a rainfall shower, moments from Soho\'s theatres and restaurants.'),
  _room(
      'bale-fam',
      2,
      'Garden Family Room',
      'Family Room',
      240,
      4.7,
      121,
      4,
      ['Twin Bed', 'King Bed', 'Wifi', 'Pool', 'Kitchen', 'Parking'],
      'Two bedrooms around a leafy garden terrace, with a kids\' corner, a kitchenette and an indoor pool, minutes from the O2 and the cable car across the Thames.'),
  _room('bale-pool', 2, 'Pool View Suite', 'Suite', 320, 4.8, 77, 2, ['King Bed', 'Wifi', 'Pool', 'Balcony', 'Spa', 'Air con'],
      'Wake up to sunrise over the Thames from a private balcony, with the O2 right on your doorstep. The suite includes a daybed, a double vanity and an in-room tea and coffee station.'),
  _room('raf-grand', 3, 'Grand Deluxe', 'Double Room', 290, 4.9, 203, 2, ['King Bed', 'Wifi', 'Bathtub', 'Bar', 'Gym', 'Breakfast'],
      'Regency elegance with modern comfort: high ceilings, a marble bathroom and a turn-down service, steps from Oxford Street and Regent Street. Afternoon tea is included for every stay.'),
  _room('raf-single', 3, 'Heritage Single', 'Single Room', 175, 4.7, 61, 1, ['Queen Bed', 'Wifi', 'Air con', 'Gym'],
      'A calm single room decorated in classic oak and linen, with a writing desk and a view over the heritage courtyard.'),
  _room('larose-fam', 4, 'Riverside Family Room', 'Family Room', 130, 4.5, 40, 4, ['Twin Bed', 'Queen Bed', 'Wifi', 'Parking', 'Balcony'],
      'Spacious and relaxed, with a balcony overlooking the City, one queen bed and two twin beds. Walking tours of Spitalfields and Brick Lane can be arranged at reception.'),
  _room('larose-single', 4, 'Studio Single', 'Single Room', 70, 4.3, 27, 1, ['Queen Bed', 'Wifi', 'Air con', 'TV'],
      'A simple, sunny studio a few steps from Old Spitalfields Market. Great value for short stays near Liverpool Street station.'),
];

/// Live data: filled from the API by AppState.bootstrap(), sample data when offline.
List<Hotel> hotels = sampleHotels;
List<Room> allRooms = sampleRooms;

// ---------- pricing & dates ----------

/// Price breakdown for a stay, as calculated by the server (GET /rooms/:id/quote).
/// The app never works out taxes or fees itself, so this always matches what a booking costs.
class Quote {
  const Quote({
    required this.nights,
    required this.rooms,
    required this.nightlyPrice,
    required this.subtotal,
    required this.taxRate,
    required this.taxes,
    required this.serviceFee,
    required this.total,
  });
  final int nights, rooms;
  final double nightlyPrice, subtotal, taxRate, taxes, serviceFee, total;

  factory Quote.fromJson(Map<String, dynamic> j) {
    double d(String k) => (j[k] as num).toDouble();
    return Quote(
      nights: j['nights'] as int,
      rooms: j['rooms'] as int,
      nightlyPrice: d('nightlyPrice'),
      subtotal: d('subtotal'),
      taxRate: d('taxRate'),
      taxes: d('taxes'),
      serviceFee: d('serviceFee'),
      total: d('total'),
    );
  }
}

int nightsBetween(DateTime a, DateTime b) => DateTime.utc(b.year, b.month, b.day).difference(DateTime.utc(a.year, a.month, a.day)).inDays;

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

String fmtDate(DateTime d) => '${_days[d.weekday - 1]}, ${d.day} ${_months[d.month - 1]}';
String fmtLong(DateTime d) => '${d.day} ${_months[d.month - 1]} ${d.year}';
String money(num v, {bool cents = false}) => '£${v.toStringAsFixed(cents ? 2 : 0)}';

// ---------- state ----------

String _ymd(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

class Account {
  const Account(this.id, this.name, this.email, this.phone, this.role);
  final int id;
  final String name, email, role;
  final String? phone;

  factory Account.fromJson(Map<String, dynamic> j) =>
      Account(j['id'] as int, j['name'] as String, j['email'] as String, j['phone'] as String?, j['role'] as String);
}

class Booking {
  Booking({
    required this.ref,
    required this.room,
    required this.checkIn,
    required this.checkOut,
    required this.adults,
    required this.children,
    required this.rooms,
    required this.guestName,
    required this.total,
    this.status = 'confirmed',
  });
  final String ref, guestName;
  final Room room;
  final DateTime checkIn, checkOut;
  final int adults, children, rooms;
  final double total;

  /// 'confirmed' or 'cancelled' (the server keeps cancelled bookings for history).
  String status;

  int get nights => nightsBetween(checkIn, checkOut);
  int get guests => adults + children;
  bool get cancelled => status == 'cancelled';

  /// UK date, the same rule the server uses for cancellations.
  static DateTime get _today => ukToday();

  bool get completed => !cancelled && !checkOut.isAfter(_today);
  bool get inProgress => !cancelled && !checkIn.isAfter(_today) && checkOut.isAfter(_today);
  bool get upcoming => !cancelled && checkIn.isAfter(_today);

  /// Still to come or under way; cancelled and past stays are history only.
  bool get active => upcoming || inProgress;

  /// Matches the server rule: guests can cancel only before the check-in date.
  bool get canCancel => upcoming;

  factory Booking.fromJson(Map<String, dynamic> j) {
    final r = j['room'] as Map<String, dynamic>;
    final h = j['hotel'] as Map<String, dynamic>;
    Room? found;
    for (final x in allRooms) {
      if (x.id == r['id']) {
        found = x;
        break;
      }
    }
    final room = found ??
        Room(
          id: r['id'] as String,
          hotel: Hotel('', h['name'] as String, h['city'] as String, 0, 0),
          title: r['title'] as String,
          type: r['type'] as String,
          price: 0,
          rating: 0,
          reviews: 0,
          maxGuests: 1,
          amenities: const [],
          description: '',
          imageUrls: r['image'] == null ? null : [r['image'] as String],
        );
    return Booking(
      ref: j['ref'] as String,
      room: room,
      checkIn: DateTime.parse(j['checkIn'] as String),
      checkOut: DateTime.parse(j['checkOut'] as String),
      adults: j['adults'] as int,
      children: j['children'] as int,
      rooms: j['rooms'] as int,
      guestName: (j['guest'] as Map<String, dynamic>)['name'] as String,
      total: ((j['pricing'] as Map<String, dynamic>)['total'] as num).toDouble(),
      status: (j['status'] as String?) ?? 'confirmed',
    );
  }
}

class AppState extends ChangeNotifier {
  AppState._();
  static final instance = AppState._();

  final api = ApiClient();
  bool loading = true;
  bool online = false;
  Account? account;

  final Set<String> _favs = {};
  final List<Booking> _bookings = [];
  String _localName = 'Guest';

  String get userName => account?.name ?? _localName;
  String get phone => account?.phone ?? '';
  List<Booking> get bookings => List.unmodifiable(_bookings);
  List<Room> get favoriteRooms => allRooms.where((r) => _favs.contains(r.id)).toList();
  bool isFav(String id) => _favs.contains(id);

  /// Loads hotels and rooms from the backend; falls back to built-in sample data (offline mode).
  Future<void> bootstrap() async {
    loading = true;
    notifyListeners();
    try {
      final h = await api.get('/hotels');
      final byId = <String, Hotel>{};
      for (final j in h['hotels'] as List) {
        final hotel = Hotel.fromJson(j as Map<String, dynamic>);
        byId[hotel.id] = hotel;
      }
      final r = await api.get('/rooms');
      hotels = byId.values.toList();
      allRooms = [for (final j in r['rooms'] as List) Room.fromJson(j as Map<String, dynamic>, byId)];
      online = true;
      if (account == null) {
        await _restoreSession();
      } else {
        await _loadUserData();
      }
    } catch (_) {
      hotels = sampleHotels;
      allRooms = sampleRooms;
      online = false;
      if (account == null && _favs.isEmpty) _favs.addAll({'rose-sup', 'raf-grand'});
    }
    loading = false;
    notifyListeners();
  }

  // ---- auth ----

  Future<void> login(String email, String password) => _authenticate('/auth/login', {'email': email, 'password': password});

  Future<void> register({required String name, required String email, required String password, String? phone}) =>
      _authenticate('/auth/register', {'name': name, 'email': email, 'password': password, 'phone': phone});

  Future<void> _authenticate(String path, Map<String, dynamic> body) async {
    final d = await api.post(path, body: body);
    api.token = d['token'] as String;
    account = Account.fromJson(d['user'] as Map<String, dynamic>);
    await _saveToken(api.token);
    await _loadUserData();
    notifyListeners();
  }

  /// The login token is a credential, so it lives in the platform's encrypted store
  /// (Android Keystore, Windows Credential Manager), not in plain shared_preferences.
  static const _secure = FlutterSecureStorage();
  static const _tokenKey = 'token';

  Future<void> _saveToken(String? token) async {
    try {
      if (token == null) {
        await _secure.delete(key: _tokenKey);
      } else {
        await _secure.write(key: _tokenKey, value: token);
      }
    } catch (_) {}
  }

  /// Reads the saved token, moving one left in shared_preferences by an older
  /// version of the app into secure storage and deleting the plain copy.
  Future<String?> _readToken() async {
    final t = await _secure.read(key: _tokenKey);
    if (t != null) return t;
    final p = await SharedPreferences.getInstance();
    final legacy = p.getString(_tokenKey);
    if (legacy == null) return null;
    await _secure.write(key: _tokenKey, value: legacy);
    await p.remove(_tokenKey);
    return legacy;
  }

  /// Re-uses the saved login after an app restart.
  Future<void> _restoreSession() async {
    try {
      final t = await _readToken();
      if (t == null) return;
      api.token = t;
      final d = await api.get('/auth/me');
      account = Account.fromJson(d['user'] as Map<String, dynamic>);
      await _loadUserData();
    } on ApiException catch (e) {
      if (e.status == 401) {
        api.token = null;
        account = null;
        await _saveToken(null);
      }
    } catch (_) {}
  }

  Future<void> _loadUserData() async {
    final f = await api.get('/favorites');
    _favs
      ..clear()
      ..addAll([for (final r in f['rooms'] as List) (r as Map<String, dynamic>)['id'] as String]);
    await _fetchBookings();
  }

  Future<void> _fetchBookings() async {
    final b = await api.get('/bookings');
    final list = [for (final j in b['bookings'] as List) Booking.fromJson(j as Map<String, dynamic>)];
    // Active stays first (soonest check-in first), then past ones, cancelled last.
    int rank(Booking x) => x.cancelled ? 2 : (x.completed ? 1 : 0);
    list.sort((a, b) {
      final r = rank(a).compareTo(rank(b));
      if (r != 0) return r;
      return rank(a) == 0 ? a.checkIn.compareTo(b.checkIn) : b.checkIn.compareTo(a.checkIn);
    });
    _bookings
      ..clear()
      ..addAll(list);
  }

  /// Re-reads bookings from the server (e.g. when opening My bookings or pulling to refresh).
  Future<void> refreshBookings() async {
    if (!online || account == null) return;
    try {
      await _fetchBookings();
      notifyListeners();
    } catch (_) {
      // keep what we have; the screen still works with the cached list
    }
  }

  void logout() {
    _saveToken(null);
    api.token = null;
    account = null;
    _bookings.clear();
    _favs.clear();
    if (!online) _favs.addAll({'rose-sup', 'raf-grand'});
    notifyListeners();
  }

  /// Permanently deletes the account and its bookings on the server, then logs out.
  /// The server asks for the password again; a wrong one throws [ApiException] (401).
  Future<void> deleteAccount(String password) async {
    await api.delete('/auth/me', body: {'password': password});
    logout();
  }

  Future<void> setName(String name) async {
    if (online && account != null) {
      final d = await api.patch('/auth/me', body: {'name': name, 'phone': account!.phone});
      account = Account.fromJson(d['user'] as Map<String, dynamic>);
    } else {
      _localName = name;
    }
    notifyListeners();
  }

  // ---- favorites ----

  Future<void> toggleFav(String id) async {
    final was = _favs.contains(id);
    if (was) {
      _favs.remove(id);
    } else {
      _favs.add(id);
    }
    notifyListeners();
    if (online && account != null) {
      try {
        if (was) {
          await api.delete('/favorites/$id');
        } else {
          await api.put('/favorites/$id');
        }
      } catch (_) {
        // revert on failure
        if (was) {
          _favs.add(id);
        } else {
          _favs.remove(id);
        }
        notifyListeners();
      }
    }
  }

  // ---- bookings ----

  /// Free rooms for the dates, or null when offline / unknown.
  Future<int?> availability(String roomId, DateTime checkIn, DateTime checkOut) async {
    if (!online) return null;
    try {
      final d = await api.get('/rooms/$roomId/availability?checkIn=${_ymd(checkIn)}&checkOut=${_ymd(checkOut)}');
      return (d['available'] as num).toInt();
    } catch (_) {
      return null;
    }
  }

  /// The server's price breakdown for the stay, or null in offline mode.
  /// Throws [ApiException] when the server is reachable but refuses the request.
  Future<Quote?> quote(String roomId, DateTime checkIn, DateTime checkOut, int rooms) async {
    if (!online) return null;
    final d = await api.get('/rooms/$roomId/quote?checkIn=${_ymd(checkIn)}&checkOut=${_ymd(checkOut)}&rooms=$rooms');
    return Quote.fromJson(d['quote'] as Map<String, dynamic>);
  }

  /// Ids of rooms free for the dates, or null when offline / unknown (= don't filter).
  Future<Set<String>?> availableRoomIds(DateTime checkIn, DateTime checkOut) async {
    if (!online) return null;
    try {
      final d = await api.get('/rooms?checkIn=${_ymd(checkIn)}&checkOut=${_ymd(checkOut)}');
      return {for (final r in d['rooms'] as List) (r as Map<String, dynamic>)['id'] as String};
    } catch (_) {
      return null;
    }
  }

  Future<Booking> createBooking({
    required Room room,
    required DateTime checkIn,
    required DateTime checkOut,
    required int adults,
    required int children,
    required int rooms,
    required String name,
    required String email,
    required String phone,
    required String notes,
    required String payment,
  }) async {
    if (online && account != null) {
      final d = await api.post('/bookings', body: {
        'roomId': room.id,
        'checkIn': _ymd(checkIn),
        'checkOut': _ymd(checkOut),
        'adults': adults,
        'children': children,
        'rooms': rooms,
        'guest': {'name': name, 'email': email, 'phone': phone},
        'notes': notes,
        'paymentMethod': payment,
      });
      final b = Booking.fromJson(d['booking'] as Map<String, dynamic>);
      _bookings.insert(0, b);
      notifyListeners();
      return b;
    }
    // Offline mode: simulate the round trip and keep the booking in memory.
    // Taxes and fees are only known to the server, so offline mode records the room price alone.
    await Future<void>.delayed(const Duration(milliseconds: 900));
    final b = Booking(
      ref: 'SE-${100000 + Random().nextInt(900000)}',
      room: room,
      checkIn: checkIn,
      checkOut: checkOut,
      adults: adults,
      children: children,
      rooms: rooms,
      guestName: name,
      total: room.price * nightsBetween(checkIn, checkOut) * rooms,
    );
    _bookings.insert(0, b);
    notifyListeners();
    return b;
  }

  Future<void> cancel(String ref) async {
    if (online && account != null) {
      try {
        await api.post('/bookings/$ref/cancel');
      } on ApiException catch (e) {
        // Already cancelled elsewhere (or by a double tap): just sync with the server.
        if (e.status != 409) rethrow;
        await refreshBookings();
        if (_bookings.any((b) => b.ref == ref && b.cancelled)) return;
        rethrow;
      }
    }
    // Keep it in the list, marked cancelled, so the history matches the server.
    for (final b in _bookings) {
      if (b.ref == ref) b.status = 'cancelled';
    }
    notifyListeners();
  }
}
