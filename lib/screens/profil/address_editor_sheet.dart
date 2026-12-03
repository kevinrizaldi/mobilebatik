import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:latlong2/latlong.dart';
import '../../data/profile_store.dart';
import '../../services/api_client.dart';
import '../../services/shipping_service.dart';
import '../../theme/app_theme.dart';
import 'profil_shared_widgets.dart';
import 'region_picker_sheet.dart';

class AddressEditor extends StatefulWidget {
  final ProfileAddress? address;
  const AddressEditor({this.address});

  @override
  State<AddressEditor> createState() => AddressEditorState();
}

class AddressEditorState extends State<AddressEditor> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _recipient;
  late final TextEditingController _phone;
  late final TextEditingController _address;
  late final TextEditingController _detailLainnya;
  late final TextEditingController _customLabelController;

  String _label = 'Rumah';
  String? _province;
  int? _provinceId;
  String? _city;
  int? _cityId;
  String? _district;
  int? _districtId;
  String? _postalCode;
  double? _latitude;
  double? _longitude;
  late bool _primary;
  bool _isSaving = false;
  String? _regionError;

  late final MapController _mapController = MapController();
  bool _isSearchingMap = false;
  bool _isResolvingAddress = false;
  String? _pinAddressHint;
  String? _geoErrorMsg;
  bool _autoSyncedFromMap = false;

  @override
  void initState() {
    super.initState();
    final initial = widget.address;
    _recipient = TextEditingController(
      text: initial?.recipient ?? ProfileStore.instance.name,
    );
    _phone = TextEditingController(
      text: initial?.phone ?? ProfileStore.instance.phone,
    );
    _address = TextEditingController(text: initial?.address ?? '');
    _detailLainnya =
        TextEditingController(text: initial?.detailLainnya ?? '');

    final currentLabel = initial?.label ?? 'Rumah';
    if (currentLabel == 'Rumah' || currentLabel == 'Kantor') {
      _label = currentLabel;
      _customLabelController = TextEditingController();
    } else {
      _label = 'Lainnya';
      _customLabelController = TextEditingController(text: currentLabel);
    }

    _province = initial?.province;
    _provinceId = initial?.provinceId;
    _city = initial?.city;
    _cityId = initial?.cityId;
    _district = initial?.district;
    _districtId = initial?.districtId;
    _postalCode = initial?.postalCode;
    _latitude = initial?.latitude;
    _longitude = initial?.longitude;
    _primary = initial?.isPrimary ?? ProfileStore.instance.addresses.isEmpty;

    if (_latitude != null && _longitude != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _reverseGeocode(_latitude!, _longitude!);
      });
    }
  }

  @override
  void dispose() {
    _mapController.dispose();
    _recipient.dispose();
    _phone.dispose();
    _address.dispose();
    _detailLainnya.dispose();
    _customLabelController.dispose();
    super.dispose();
  }

  String get _regionDisplay {
    final parts = <String>[];
    if (_province != null && _province!.isNotEmpty) parts.add(_province!);
    if (_city != null && _city!.isNotEmpty) parts.add(_city!);
    if (_district != null && _district!.isNotEmpty) {
      parts.add('Kec. $_district');
    }
    if (_postalCode != null && _postalCode!.isNotEmpty) {
      parts.add(_postalCode!);
    }
    return parts.join(', ');
  }

  Future<void> _pickRegion() async {
    final res = await showModalBottomSheet<RegionSelectionResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => RegionPickerSheet(
        initialProvinceId: _provinceId,
        initialCityId: _cityId,
        initialDistrict: _district,
        initialPostalCode: _postalCode,
      ),
    );

    if (res != null) {
      setState(() {
        _province = res.province;
        _provinceId = res.provinceId;
        _city = res.city;
        _cityId = res.cityId;
        _district = res.district;
        _districtId = res.districtId;
        _postalCode = res.postalCode;
        _regionError = null;
        _autoSyncedFromMap = false;
      });

      await _syncMapToSelectedRegion(
        district: res.district,
        city: res.city,
        province: res.province,
      );
    }
  }

  Future<void> _syncMapToSelectedRegion({
    String? district,
    String? city,
    String? province,
  }) async {
    final jalan = _address.text.trim();
    final kec = district ?? _district ?? '';
    final kota = city ?? _city ?? '';
    final prov = province ?? _province ?? '';

    if (jalan.isEmpty && kec.isEmpty && kota.isEmpty && prov.isEmpty) return;

    setState(() {
      _isSearchingMap = true;
      _geoErrorMsg = null;
    });

    try {
      final queryParams = <String, String>{};
      if (jalan.isNotEmpty) queryParams['jalan'] = jalan;
      if (kec.isNotEmpty) queryParams['kecamatan'] = kec;
      if (kota.isNotEmpty) queryParams['kota'] = kota;
      if (prov.isNotEmpty) queryParams['provinsi'] = prov;

      final res = await ApiClient.instance.get(
        '/alamat/geocode',
        query: queryParams,
        auth: false,
      );

      if (res['success'] == true && res['found'] == true) {
        final lat = (res['latitude'] as num).toDouble();
        final lng = (res['longitude'] as num).toDouble();
        if (mounted) {
          setState(() {
            _latitude = lat;
            _longitude = lng;
            _pinAddressHint = res['display_name'] as String?;
          });
          try {
            final double zoom = jalan.isNotEmpty
                ? 16.5
                : (kec.isNotEmpty ? 14.5 : (kota.isNotEmpty ? 12.5 : 9.5));
            _mapController.move(LatLng(lat, lng), zoom);
          } catch (_) {}
        }
      }
    } catch (_) {
      // Non-blocking auto-sync
    } finally {
      if (mounted) {
        setState(() => _isSearchingMap = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final isAdd = widget.address == null;
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.88,
      ),
      padding: EdgeInsets.fromLTRB(18, 18, 18, bottomInset + 18),
      child: Form(
        key: _formKey,
        child: ListView(
          shrinkWrap: true,
          children: [
            // Header bar
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isAdd ? 'Tambah Alamat Baru' : 'Ubah Alamat',
                        style: GoogleFonts.outfit(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textMain,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Lengkapi data alamat untuk pengiriman pesanan.',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12,
                          color: AppTheme.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, size: 20),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const Divider(color: Color(0xFFECE4D8), height: 20),

            // Baris 1: Nama Lengkap & Nomor Telepon
            Text(
              'Nama Lengkap *',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF6B5E51),
              ),
            ),
            const SizedBox(height: 6),
            TextFormField(
              controller: _recipient,
              validator: (v) => requiredField(v, 'Nama lengkap penerima'),
              style: GoogleFonts.plusJakartaSans(fontSize: 13),
              decoration: inputDecoration(hint: 'Nama Lengkap Penerima'),
            ),
            const SizedBox(height: 12),

            Text(
              'Nomor Telepon *',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF6B5E51),
              ),
            ),
            const SizedBox(height: 6),
            TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9+]')),
                LengthLimitingTextInputFormatter(16),
              ],
              validator: (v) {
                final req = requiredField(v, 'Nomor telepon');
                if (req != null) return req;
                final trimmed = v!.trim();
                if (!RegExp(r'^(\+62|62|08)[0-9]{8,13}$').hasMatch(trimmed)) {
                  return 'Nomor telepon harus diawali 08 atau +62 (10-15 digit)';
                }
                return null;
              },
              style: GoogleFonts.plusJakartaSans(fontSize: 13),
              decoration: inputDecoration(
                hint: 'Nomor Telepon (08xxxxxxxxxx atau +62xxxxxxxxxx)',
              ),
            ),
            const SizedBox(height: 14),

            // Baris 2: Pemilih Wilayah Terpadu (Provinsi, Kota, Kecamatan, Kode Pos)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Provinsi, Kota, Kecamatan, Kode Pos *',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF6B5E51),
                  ),
                ),
                if (_province != null)
                  GestureDetector(
                    onTap: () {
                      setState(() {
                        _province = null;
                        _provinceId = null;
                        _city = null;
                        _cityId = null;
                        _district = null;
                        _districtId = null;
                        _postalCode = null;
                      });
                    },
                    child: Text(
                      'Reset',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11,
                        color: AppTheme.textMuted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            InkWell(
              onTap: _pickRegion,
              borderRadius: BorderRadius.circular(10),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: _regionError != null
                        ? Colors.red.shade700
                        : const Color(0xFFDECDB8),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        _regionDisplay.isNotEmpty
                            ? _regionDisplay
                            : 'Pilih Provinsi, Kota, Kecamatan, Kode Pos',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 13,
                          fontWeight: _regionDisplay.isNotEmpty
                              ? FontWeight.w600
                              : FontWeight.w400,
                          color: _regionDisplay.isNotEmpty
                              ? AppTheme.textMain
                              : AppTheme.textMuted,
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: AppTheme.textMuted,
                      size: 20,
                    ),
                  ],
                ),
              ),
            ),
            if (_regionError != null) ...[
              const SizedBox(height: 4),
              Text(
                _regionError!,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 11,
                  color: Colors.red.shade700,
                ),
              ),
            ] else if (_autoSyncedFromMap && _regionDisplay.isNotEmpty) ...[
              const SizedBox(height: 4),
              Row(
                children: [
                  const Icon(
                    Icons.check_circle_rounded,
                    size: 13,
                    color: Color(0xFF2E7D32),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      'Wilayah otomatis disinkronkan dengan titik lokasi peta.',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11,
                        color: const Color(0xFF2E7D32),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 14),

            // Baris 3: Nama Jalan, Gedung, No. Rumah
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Nama Jalan, Gedung, No. Rumah *',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF6B5E51),
                  ),
                ),
                InkWell(
                  onTap: _isSearchingMap ? null : _searchAddressLocation,
                  borderRadius: BorderRadius.circular(6),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 2,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_isSearchingMap)
                          const SizedBox(
                            width: 12,
                            height: 12,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Color(0xFF8C6226),
                            ),
                          )
                        else
                          const Icon(
                            Icons.search,
                            size: 14,
                            color: Color(0xFF8C6226),
                          ),
                        const SizedBox(width: 4),
                        Text(
                          _isSearchingMap ? 'Mencari...' : 'Cari di Peta',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF8C6226),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            TextFormField(
              controller: _address,
              maxLines: 3,
              validator: (v) => requiredField(v, 'Nama jalan dan nomor rumah'),
              style: GoogleFonts.plusJakartaSans(fontSize: 13),
              decoration: inputDecoration(
                hint:
                    'Nama Jalan, Nomor Gedung/Rumah, RT/RW, Patokan khusus...',
              ),
            ),
            const SizedBox(height: 14),

            // Field: Detail Lainnya (Cth: Blok / Unit No., Patokan)
            Text(
              'Detail Lainnya (Cth: Blok / Unit No., Patokan)',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF6B5E51),
              ),
            ),
            const SizedBox(height: 6),
            TextFormField(
              controller: _detailLainnya,
              style: GoogleFonts.plusJakartaSans(fontSize: 13),
              decoration: inputDecoration(
                hint: 'Detail Lainnya (Cth: Blok / Unit No., Patokan)',
              ),
            ),
            const SizedBox(height: 14),

            // Baris 4: Titik Pin Lokasi (Peta)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'TITIK PIN LOKASI (PETA)',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF6B5E51),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Klik peta atau geser pin merah ke lokasi rumah yang tepat.',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11,
                          color: AppTheme.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Leaflet Map Container
            Container(
              height: 230,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFECE4D8)),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Stack(
                  children: [
                    FlutterMap(
                      mapController: _mapController,
                      options: MapOptions(
                        initialCenter: LatLng(
                          _latitude ?? -7.5666,
                          _longitude ?? 110.8290,
                        ),
                        initialZoom: _latitude != null ? 16.0 : 13.0,
                        onTap: (tapPosition, point) {
                          final lat = double.parse(
                            point.latitude.toStringAsFixed(7),
                          );
                          final lng = double.parse(
                            point.longitude.toStringAsFixed(7),
                          );
                          setState(() {
                            _latitude = lat;
                            _longitude = lng;
                            _geoErrorMsg = null;
                          });
                          _reverseGeocode(lat, lng);
                        },
                        interactionOptions: const InteractionOptions(
                          flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                        ),
                      ),
                      children: [
                        TileLayer(
                          urlTemplate:
                              'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                          userAgentPackageName: 'com.hamzahstyle.mobilebatik',
                          maxZoom: 19,
                        ),
                        if (_latitude != null && _longitude != null)
                          MarkerLayer(
                            markers: [
                              Marker(
                                point: LatLng(_latitude!, _longitude!),
                                width: 42,
                                height: 42,
                                alignment: Alignment.topCenter,
                                child: const Icon(
                                  Icons.location_on,
                                  size: 40,
                                  color: Color(0xFFE53935),
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),

                    // Zoom Controls overlay (+ / -) in top-left
                    Positioned(
                      top: 10,
                      left: 10,
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFFDECDB8)),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.1),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            InkWell(
                              onTap: () {
                                final currentZoom = _mapController.camera.zoom;
                                _mapController.move(
                                  _mapController.camera.center,
                                  (currentZoom + 1).clamp(3.0, 19.0),
                                );
                              },
                              child: const SizedBox(
                                width: 32,
                                height: 32,
                                child: Center(
                                  child: Icon(
                                    Icons.add,
                                    size: 18,
                                    color: Color(0xFF4A3E31),
                                  ),
                                ),
                              ),
                            ),
                            Container(
                              width: 24,
                              height: 1,
                              color: const Color(0xFFECE4D8),
                            ),
                            InkWell(
                              onTap: () {
                                final currentZoom = _mapController.camera.zoom;
                                _mapController.move(
                                  _mapController.camera.center,
                                  (currentZoom - 1).clamp(3.0, 19.0),
                                );
                              },
                              child: const SizedBox(
                                width: 32,
                                height: 32,
                                child: Center(
                                  child: Icon(
                                    Icons.remove,
                                    size: 18,
                                    color: Color(0xFF4A3E31),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Resolving address / Searching map indicator overlay
                    if (_isResolvingAddress || _isSearchingMap)
                      Positioned(
                        top: 10,
                        right: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.92),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: const Color(0xFFDECDB8)),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.08),
                                blurRadius: 4,
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const SizedBox(
                                width: 8,
                                height: 8,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Color(0xFF8C6226),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                _isSearchingMap
                                    ? 'Menyesuaikan peta...'
                                    : 'Mencari nama jalan...',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.textMain,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),

            // Koordinat, Patokan & Action Bar below map
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_latitude != null && _longitude != null) ...[
                        Text(
                          'Koordinat: ${_latitude!.toStringAsFixed(6)}, ${_longitude!.toStringAsFixed(6)}',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF4A3E31),
                          ),
                        ),
                        if (_pinAddressHint != null &&
                            _pinAddressHint!.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              'Patokan: $_pinAddressHint',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 10,
                                color: AppTheme.textMuted,
                                fontStyle: FontStyle.italic,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ] else
                        Text(
                          'Belum ada titik pin yang dipilih.',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 11,
                            color: AppTheme.textMuted,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_latitude != null && _longitude != null)
                      TextButton(
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 4,
                          ),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        onPressed: () {
                          setState(() {
                            _latitude = null;
                            _longitude = null;
                            _pinAddressHint = null;
                          });
                        },
                        child: Text(
                          'Hapus Pin',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Colors.red.shade700,
                          ),
                        ),
                      ),
                    if (_latitude != null && _longitude != null)
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppTheme.primaryDark,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                        onPressed: _confirmLocation,
                        icon: const Icon(
                          Icons.check,
                          size: 13,
                          color: Colors.white,
                        ),
                        label: Text(
                          'Konfirmasi Lokasi',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      )
                    else
                      OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          side: const BorderSide(color: Color(0xFFDECDB8)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                        onPressed: _confirmLocation,
                        child: Text(
                          'Konfirmasi Lokasi',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textMain,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),

            // Pesan Status Geolocation Non-blocking
            if (_geoErrorMsg != null) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFBEB),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFFDE68A)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('ℹ️', style: TextStyle(fontSize: 13)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _geoErrorMsg!,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11,
                          color: const Color(0xFF92400E),
                          height: 1.3,
                        ),
                      ),
                    ),
                    InkWell(
                      onTap: () => setState(() => _geoErrorMsg = null),
                      child: const Padding(
                        padding: EdgeInsets.all(2),
                        child: Icon(
                          Icons.close,
                          size: 14,
                          color: Color(0xFF92400E),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 14),

            // Baris 5: Tandai Sebagai
            Text(
              'Tandai Sebagai',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF6B5E51),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                _buildLabelChip('Rumah', Icons.home_outlined),
                const SizedBox(width: 8),
                _buildLabelChip('Kantor', Icons.business_outlined),
                const SizedBox(width: 8),
                _buildLabelChip('Lainnya', Icons.bookmark_border_rounded),
              ],
            ),
            if (_label == 'Lainnya') ...[
              const SizedBox(height: 8),
              TextFormField(
                controller: _customLabelController,
                style: GoogleFonts.plusJakartaSans(fontSize: 13),
                decoration: inputDecoration(
                  hint: 'Masukkan label (mis. Toko, Kos, Gudang)',
                ),
              ),
            ],
            const SizedBox(height: 12),

            // Baris 6: Atur Sebagai Alamat Utama
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              value: _primary,
              activeThumbColor: AppTheme.primaryDark,
              activeTrackColor: AppTheme.primaryDark.withValues(alpha: 0.5),
              title: Text(
                'Atur sebagai Alamat Utama',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: Text(
                'Alamat ini akan otomatis dipilih saat checkout',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 11,
                  color: AppTheme.textMuted,
                ),
              ),
              onChanged: (value) => setState(() => _primary = value),
            ),
            const SizedBox(height: 16),

            // Footer Actions
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      side: const BorderSide(color: Color(0xFFDECDB8)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onPressed: () => Navigator.pop(context),
                    child: Text(
                      'Nanti Saja',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textMain,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppTheme.primaryDark,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onPressed: _isSaving ? null : _save,
                    child: _isSaving
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : Text(
                            isAdd ? 'Simpan Alamat' : 'Simpan Perubahan',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLabelChip(String labelName, IconData icon) {
    final isSelected = _label == labelName;
    return InkWell(
      onTap: () => setState(() => _label = labelName),
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.primaryDark : Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? AppTheme.primaryDark : const Color(0xFFDECDB8),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 15,
              color: isSelected ? Colors.white : AppTheme.textMain,
            ),
            const SizedBox(width: 6),
            Text(
              labelName,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: isSelected ? Colors.white : AppTheme.textMain,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showCoordinateDialog() {
    final latController = TextEditingController(
      text: _latitude != null ? _latitude.toString() : '',
    );
    final lngController = TextEditingController(
      text: _longitude != null ? _longitude.toString() : '',
    );
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          'Konfirmasi Titik Koordinat',
          style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: latController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true, signed: true),
              style: GoogleFonts.spaceMono(fontSize: 13),
              decoration: inputDecoration(hint: 'Latitude (mis. -7.7956)'),
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: lngController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true, signed: true),
              style: GoogleFonts.spaceMono(fontSize: 13),
              decoration: inputDecoration(hint: 'Longitude (mis. 110.3695)'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.primaryDark,
            ),
            onPressed: () {
              final lat = double.tryParse(latController.text.trim());
              final lng = double.tryParse(lngController.text.trim());
              setState(() {
                _latitude = lat;
                _longitude = lng;
              });
              if (lat != null && lng != null) {
                try {
                  _mapController.move(LatLng(lat, lng), 16.5);
                } catch (_) {}
                _reverseGeocode(lat, lng);
              }
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Titik lokasi berhasil dikonfirmasi.'),
                  duration: Duration(seconds: 2),
                  backgroundColor: Color(0xFF2E7D32),
                ),
              );
            },
            child: const Text('Konfirmasi Lokasi'),
          ),
        ],
      ),
    );
  }

  void _confirmLocation() {
    if (_latitude != null && _longitude != null) {
      _reverseGeocode(_latitude!, _longitude!);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Titik lokasi berhasil dikonfirmasi (${_latitude!.toStringAsFixed(5)}, ${_longitude!.toStringAsFixed(5)})',
          ),
          duration: const Duration(seconds: 2),
          backgroundColor: const Color(0xFF2E7D32),
        ),
      );
    } else {
      _showCoordinateDialog();
    }
  }

  Future<void> _reverseGeocode(double lat, double lng) async {
    if (!mounted) return;
    setState(() => _isResolvingAddress = true);
    try {
      final res = await ApiClient.instance.get(
        '/alamat/reverse-geocode',
        query: {'lat': lat.toString(), 'lng': lng.toString()},
        auth: false,
      );
      if (mounted && res['success'] == true) {
        final hint = res['display_name'] as String?;
        final matched = res['matched_region'];
        final addr = res['address'] as Map<String, dynamic>?;
        final rawPostcode = res['postcode']?.toString();

        setState(() {
          if (hint != null && hint.isNotEmpty) {
            _pinAddressHint = hint;
          }

          if (matched is Map) {
            final prov = matched['province']?.toString();
            final provId = matched['province_id'] != null
                ? int.tryParse(matched['province_id'].toString())
                : null;
            final city = matched['city']?.toString();
            final cityId = matched['city_id'] != null
                ? int.tryParse(matched['city_id'].toString())
                : null;
            final district = matched['district']?.toString();
            final districtId = matched['district_id'] != null
                ? int.tryParse(matched['district_id'].toString())
                : null;
            final postal = matched['postal_code']?.toString() ?? rawPostcode;

            if (prov != null && prov.isNotEmpty) {
              _province = prov;
              _provinceId = provId;
            }
            if (city != null && city.isNotEmpty) {
              _city = city;
              _cityId = cityId;
            }
            if (district != null && district.isNotEmpty) {
              _district = district;
              _districtId = districtId;
            }
            if (postal != null && postal.isNotEmpty) {
              _postalCode = postal;
            }
            _regionError = null;
            _autoSyncedFromMap = true;
          } else if (rawPostcode != null &&
              (_postalCode == null || _postalCode!.isEmpty)) {
            _postalCode = rawPostcode;
          }
        });

        // Jika backend belum dapat mencocokkan kecamatan secara lengkap, bantu cocokan client-side
        if ((_district == null || _district!.isEmpty) && addr != null) {
          _matchDistrictClientSide(addr);
        }
      }
    } catch (_) {
      // Non-blocking reverse geocode
    } finally {
      if (mounted) {
        setState(() => _isResolvingAddress = false);
      }
    }
  }

  Future<void> _matchDistrictClientSide(Map<String, dynamic> addr) async {
    if (_cityId == null) return;
    try {
      final districts = await ShippingService.instance.fetchDistricts(_cityId!);
      if (districts.isEmpty) return;

      final candidateNames = [
        addr['suburb']?.toString() ?? '',
        addr['village']?.toString() ?? '',
        addr['neighbourhood']?.toString() ?? '',
        addr['quarter']?.toString() ?? '',
        addr['city_district']?.toString() ?? '',
      ].where((s) => s.trim().isNotEmpty).toList();

      for (final d in districts) {
        final dName = (d['district_name'] ?? '').toString().toLowerCase();
        for (final cand in candidateNames) {
          final cClean = cand
              .toLowerCase()
              .replaceAll(RegExp(r'\b(kecamatan|kec\.|kelurahan|desa)\b'), '')
              .trim();
          if (cClean.isEmpty) continue;
          if (dName == cClean || dName.contains(cClean) || cClean.contains(dName)) {
            if (mounted) {
              setState(() {
                _district = d['district_name']?.toString();
                _districtId = d['district_id'] != null
                    ? int.tryParse(d['district_id'].toString())
                    : null;
                _autoSyncedFromMap = true;
              });
            }
            return;
          }
        }
      }
    } catch (_) {}
  }

  Future<void> _searchAddressLocation() async {
    final jalan = _address.text.trim();
    final kec = _district ?? '';
    final kota = _city ?? '';
    final prov = _province ?? '';

    if (jalan.isEmpty && kec.isEmpty && kota.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Isi nama jalan atau pilih wilayah terlebih dahulu.'),
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    setState(() {
      _isSearchingMap = true;
      _geoErrorMsg = null;
    });

    try {
      final queryParams = <String, String>{};
      if (jalan.isNotEmpty) queryParams['jalan'] = jalan;
      if (kec.isNotEmpty) queryParams['kecamatan'] = kec;
      if (kota.isNotEmpty) queryParams['kota'] = kota;
      if (prov.isNotEmpty) queryParams['provinsi'] = prov;

      final res = await ApiClient.instance.get(
        '/alamat/geocode',
        query: queryParams,
        auth: false,
      );

      if (res['success'] == true && res['found'] == true) {
        final lat = (res['latitude'] as num).toDouble();
        final lng = (res['longitude'] as num).toDouble();
        if (mounted) {
          setState(() {
            _latitude = lat;
            _longitude = lng;
            _pinAddressHint = res['display_name'] as String?;
          });
          try {
            _mapController.move(LatLng(lat, lng), 16.5);
          } catch (_) {}
          _reverseGeocode(lat, lng);
        }
      } else {
        if (mounted) {
          setState(() {
            _geoErrorMsg =
                'Titik lokasi belum ditemukan otomatis di peta.\nTips: Anda bisa langsung mengetuk lokasi rumah Anda pada peta.';
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _geoErrorMsg =
              'Gagal mencari lokasi di peta. Silakan ketuk peta secara manual.';
        });
      }
    } finally {
      if (mounted) {
        setState(() => _isSearchingMap = false);
      }
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_province == null || _province!.isEmpty) {
      setState(() {
        _regionError = 'Provinsi, kota, kecamatan, dan kode pos wajib dipilih';
      });
      return;
    }

    final finalLabel = _label == 'Lainnya'
        ? (_customLabelController.text.trim().isNotEmpty
            ? _customLabelController.text.trim()
            : 'Lainnya')
        : _label;

    setState(() => _isSaving = true);

    try {
      final old = widget.address;
      await ProfileStore.instance.saveAddress(
        ProfileAddress(
          id: old?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
          label: finalLabel,
          recipient: _recipient.text.trim(),
          phone: _phone.text.trim(),
          address: _address.text.trim(),
          detailLainnya: _detailLainnya.text.trim(),
          province: _province,
          provinceId: _provinceId,
          city: _city,
          cityId: _cityId,
          district: _district,
          districtId: _districtId,
          postalCode: _postalCode,
          latitude: _latitude,
          longitude: _longitude,
          isPrimary: _primary,
        ),
      );
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            old == null
                ? 'Alamat baru berhasil ditambahkan.'
                : 'Alamat berhasil diperbarui.',
            style: GoogleFonts.plusJakartaSans(color: Colors.white),
          ),
          backgroundColor: AppTheme.primaryDark,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Gagal menyimpan alamat: $e',
            style: GoogleFonts.plusJakartaSans(color: Colors.white),
          ),
          backgroundColor: AppTheme.errorRed,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }
}


