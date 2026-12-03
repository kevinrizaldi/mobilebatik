import 'package:flutter/foundation.dart';
import '../services/api_client.dart';
import '../services/order_service.dart';
import '../services/profile_service.dart';

class ProfileAddress {
  final String id;
  String label;
  String recipient;
  String phone;
  String address;
  String? detailLainnya;
  String? province;
  int? provinceId;
  String? city;
  int? cityId;
  String? district;
  int? districtId;
  String? postalCode;
  double? latitude;
  double? longitude;
  bool isPrimary;

  ProfileAddress({
    required this.id,
    required this.label,
    required this.recipient,
    required this.phone,
    required this.address,
    this.detailLainnya,
    this.province,
    this.provinceId,
    this.city,
    this.cityId,
    this.district,
    this.districtId,
    this.postalCode,
    this.latitude,
    this.longitude,
    this.isPrimary = false,
  });

  /// Format alamat lengkap sesuai website Laravel:
  /// Alamat jalan, Kec. [Kecamatan], [Kota], [Provinsi] [Kode Pos]
  String get displayAddress {
    final parts = <String>[];
    if (address.trim().isNotEmpty) {
      parts.add(address.trim());
    }
    if (detailLainnya != null && detailLainnya!.trim().isNotEmpty) {
      parts.add('(${detailLainnya!.trim()})');
    }
    if (district != null &&
        district!.trim().isNotEmpty &&
        !address.toLowerCase().contains(district!.toLowerCase())) {
      parts.add('Kec. ${district!.trim()}');
    }
    if (city != null &&
        city!.trim().isNotEmpty &&
        !address.toLowerCase().contains(city!.toLowerCase())) {
      parts.add(city!.trim());
    }
    if (province != null &&
        province!.trim().isNotEmpty &&
        !address.toLowerCase().contains(province!.toLowerCase())) {
      parts.add(province!.trim());
    }
    final combined = parts.join(', ');
    if (postalCode != null &&
        postalCode!.trim().isNotEmpty &&
        !combined.contains(postalCode!.trim())) {
      return '$combined ${postalCode!.trim()}';
    }
    return combined.isNotEmpty ? combined : address;
  }

  /// Ringkasan wilayah: "Provinsi, Kota, Kecamatan, Kode Pos"
  String get regionSummary {
    final parts = <String>[];
    if (province != null && province!.isNotEmpty) parts.add(province!);
    if (city != null && city!.isNotEmpty) parts.add(city!);
    if (district != null && district!.isNotEmpty) parts.add('Kec. $district');
    if (postalCode != null && postalCode!.isNotEmpty) parts.add(postalCode!);
    return parts.join(', ');
  }
}

class ProfileStore extends ChangeNotifier {
  ProfileStore._();

  static final ProfileStore instance = ProfileStore._();

  // User profile fields - initialized empty, populated from server on login
  String name = '';
  String email = '';
  String phone = '';
  DateTime? birthDate;
  String gender = '';
  Uint8List? photoBytes;
  int activeOrdersCount = 0;

  final List<ProfileAddress> addresses = [];
  final List<ProfileReview> reviews = [];
  final Set<String> reviewedOrderIds = {};

  void updateProfile({
    required String name,
    required String email,
    required String phone,
    required DateTime? birthDate,
    required String gender,
  }) {
    this.name = name;
    this.email = email;
    this.phone = phone;
    this.birthDate = birthDate;
    this.gender = gender;
    notifyListeners();
  }

  void setFromUserJson(Map<String, dynamic> user) {
    final newName = user['name']?.toString();
    final newEmail = user['email']?.toString();
    final newPhone = user['phone']?.toString();
    final newBirthDate = (user['birth_date'] ?? user['tanggal_lahir'])?.toString();
    final newGender = (user['gender'] ?? user['jenis_kelamin'])?.toString();

    if (newName != null && newName.isNotEmpty) name = newName;
    if (newEmail != null && newEmail.isNotEmpty) email = newEmail;
    if (newPhone != null && newPhone.isNotEmpty) phone = newPhone;
    if (newBirthDate != null && newBirthDate.isNotEmpty) {
      try {
        birthDate = DateTime.parse(newBirthDate);
      } catch (_) {}
    }
    if (newGender != null && newGender.isNotEmpty) gender = newGender;
    final dynamic activeCount = user['active_orders_count'] ?? user['pesanan_aktif'];
    if (activeCount != null) {
      activeOrdersCount = int.tryParse('$activeCount') ?? activeOrdersCount;
    }
    // photo_url handled separately via setPhoto if needed
    notifyListeners();
  }

  void clearUserData() {
    name = '';
    email = '';
    phone = '';
    birthDate = null;
    gender = '';
    photoBytes = null;
    activeOrdersCount = 0;
    addresses.clear();
    reviews.clear();
    reviewedOrderIds.clear();
    notifyListeners();
  }

  void setPhoto(Uint8List bytes) {
    photoBytes = bytes;
    notifyListeners();
  }

  void clearPhoto() {
    photoBytes = null;
    notifyListeners();
  }

  Future<void> syncAddressesFromServer() async {
    final token = await ApiClient.instance.getToken();
    if (token == null || token.isEmpty) return;

    try {
      final serverList = await ProfileService.instance.fetchAddresses();
      bool hasPrimary = false;
      final parsed = <ProfileAddress>[];
      for (final raw in serverList) {
        final rawPrimary = raw['is_primary'] == true || raw['is_primary'] == 1;
        final isPrimary = rawPrimary && !hasPrimary;
        if (isPrimary) hasPrimary = true;
        parsed.add(
          ProfileAddress(
            id: raw['id'].toString(),
            label: raw['label']?.toString() ?? 'Rumah',
            recipient: raw['recipient_name']?.toString() ?? name,
            phone: raw['phone']?.toString() ?? phone,
            address: raw['full_address']?.toString() ?? '',
            detailLainnya: raw['detail_lainnya']?.toString(),
            province: raw['province']?.toString(),
            provinceId: int.tryParse(raw['province_id']?.toString() ?? ''),
            city: raw['city']?.toString(),
            cityId: int.tryParse(raw['city_id']?.toString() ?? ''),
            district: (raw['district'] ?? raw['kecamatan'])?.toString(),
            districtId: int.tryParse(raw['district_id']?.toString() ?? ''),
            postalCode: raw['postal_code']?.toString(),
            latitude: double.tryParse(raw['latitude']?.toString() ?? ''),
            longitude: double.tryParse(raw['longitude']?.toString() ?? ''),
            isPrimary: isPrimary,
          ),
        );
      }
      if (!hasPrimary && parsed.isNotEmpty) {
        parsed.first.isPrimary = true;
      }
      addresses
        ..clear()
        ..addAll(parsed);
      notifyListeners();
    } catch (_) {
      // Pertahankan state alamat terakhir bila gagal sync.
    }
  }

  Future<void> syncOrdersCountFromServer() async {
    final token = await ApiClient.instance.getToken();
    if (token == null || token.isEmpty) {
      activeOrdersCount = 0;
      notifyListeners();
      return;
    }

    try {
      final serverOrders = await OrderService.instance.fetchOrders();
      activeOrdersCount = serverOrders.where((raw) {
        final status = (raw['status']?.toString() ?? '').toLowerCase();
        final isCancelled = status.contains('batal');
        final isFinished = status.contains('selesai') || status.contains('diterima');
        return !isCancelled && !isFinished;
      }).length;
      notifyListeners();
    } catch (_) {
      // Pertahankan state hitungan terakhir bila gagal sync.
    }
  }

  Future<void> saveAddress(ProfileAddress address) async {
    final snapshot = addresses
        .map((e) => (address: e, isPrimary: e.isPrimary))
        .toList();
    final index = addresses.indexWhere((item) => item.id == address.id);
    if (index < 0) {
      addresses.add(address);
    } else {
      addresses[index] = address;
    }
    if (address.isPrimary) {
      for (final item in addresses) {
        if (item.id != address.id) item.isPrimary = false;
      }
    }
    notifyListeners();

    final token = await ApiClient.instance.getToken();
    if (token != null && token.isNotEmpty) {
      try {
        final numericId = int.tryParse(address.id);
        if (index >= 0 && numericId != null) {
          await ProfileService.instance.updateAddress(
            numericId,
            label: address.label,
            recipientName: address.recipient,
            phone: address.phone,
            fullAddress: address.address,
            detailLainnya: address.detailLainnya,
            province: address.province,
            provinceId: address.provinceId,
            city: address.city,
            cityId: address.cityId,
            district: address.district,
            districtId: address.districtId,
            postalCode: address.postalCode,
            latitude: address.latitude,
            longitude: address.longitude,
            isPrimary: address.isPrimary,
          );
        } else {
          await ProfileService.instance.createAddress(
            label: address.label,
            recipientName: address.recipient,
            phone: address.phone,
            fullAddress: address.address,
            detailLainnya: address.detailLainnya,
            province: address.province,
            provinceId: address.provinceId,
            city: address.city,
            cityId: address.cityId,
            district: address.district,
            districtId: address.districtId,
            postalCode: address.postalCode,
            latitude: address.latitude,
            longitude: address.longitude,
            isPrimary: address.isPrimary,
          );
        }
        await syncAddressesFromServer();
      } catch (e) {
        addresses
          ..clear()
          ..addAll(snapshot.map((s) {
            s.address.isPrimary = s.isPrimary;
            return s.address;
          }));
        notifyListeners();
        rethrow;
      }
    }
  }

  Future<bool> setPrimaryAddress(String id) async {
    final snapshot = addresses
        .map((e) => (address: e, isPrimary: e.isPrimary))
        .toList();
    for (final item in addresses) {
      item.isPrimary = (item.id == id);
    }
    notifyListeners();

    final token = await ApiClient.instance.getToken();
    final numericId = int.tryParse(id);
    if (token != null && token.isNotEmpty && numericId != null) {
      try {
        await ProfileService.instance.updateAddress(numericId, isPrimary: true);
        return true;
      } catch (_) {
        for (final s in snapshot) {
          s.address.isPrimary = s.isPrimary;
        }
        notifyListeners();
        return false;
      }
    }
    return true;
  }

  Future<bool> removeAddress(String id) async {
    final snapshot = addresses
        .map((e) => (address: e, isPrimary: e.isPrimary))
        .toList();
    addresses.removeWhere((address) => address.id == id);
    if (addresses.isNotEmpty &&
        !addresses.any((address) => address.isPrimary)) {
      addresses.first.isPrimary = true;
    }
    notifyListeners();

    final token = await ApiClient.instance.getToken();
    final numericId = int.tryParse(id);
    if (token != null && token.isNotEmpty && numericId != null) {
      try {
        await ProfileService.instance.deleteAddress(numericId);
        await syncAddressesFromServer();
        return true;
      } catch (_) {
        addresses
          ..clear()
          ..addAll(snapshot.map((s) {
            s.address.isPrimary = s.isPrimary;
            return s.address;
          }));
        notifyListeners();
        return false;
      }
    }
    return true;
  }

  void addReview(ProfileReview review) {
    reviews.insert(0, review);
    reviewedOrderIds.add(review.orderId);
    notifyListeners();
  }
}

class ProfileReview {
  final String product;
  final String date;
  final int rating;
  final String comment;
  final String imageUrl;
  final String orderId;
  final List<String> tags;
  final List<String> photos;

  const ProfileReview({
    required this.product,
    required this.date,
    required this.rating,
    required this.comment,
    required this.imageUrl,
    this.orderId = '',
    this.tags = const [],
    this.photos = const [],
  });
}
