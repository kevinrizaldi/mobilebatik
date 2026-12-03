import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../services/shipping_service.dart';
import '../../theme/app_theme.dart';
import 'profil_shared_widgets.dart';

class RegionSelectionResult {
  final String province;
  final int provinceId;
  final String city;
  final int cityId;
  final String district;
  final int? districtId;
  final String postalCode;

  const RegionSelectionResult({
    required this.province,
    required this.provinceId,
    required this.city,
    required this.cityId,
    required this.district,
    this.districtId,
    required this.postalCode,
  });
}

class RegionPickerSheet extends StatefulWidget {
  final int? initialProvinceId;
  final int? initialCityId;
  final String? initialDistrict;
  final String? initialPostalCode;

  const RegionPickerSheet({
    this.initialProvinceId,
    this.initialCityId,
    this.initialDistrict,
    this.initialPostalCode,
  });

  @override
  State<RegionPickerSheet> createState() => RegionPickerSheetState();
}

class RegionPickerSheetState extends State<RegionPickerSheet> {
  int _activeTab = 0; // 0: Provinsi, 1: Kota, 2: Kecamatan, 3: Kode Pos
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _manualDistrictController =
      TextEditingController();
  final TextEditingController _manualPostalController = TextEditingController();

  List<Map<String, dynamic>> _provinces = [];
  List<Map<String, dynamic>> _cities = [];
  List<Map<String, dynamic>> _districts = [];
  List<Map<String, dynamic>> _postalCodes = [];

  bool _loading = false;

  String? _selectedProvince;
  int? _selectedProvinceId;
  String? _selectedCity;
  int? _selectedCityId;
  String? _selectedDistrict;
  int? _selectedDistrictId;
  String? _selectedPostalCode;

  @override
  void initState() {
    super.initState();
    _loadProvinces();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _manualDistrictController.dispose();
    _manualPostalController.dispose();
    super.dispose();
  }

  Future<void> _loadProvinces() async {
    setState(() => _loading = true);
    final list = await ShippingService.instance.fetchProvinces();
    if (!mounted) return;
    setState(() {
      _provinces = list;
      _loading = false;
    });
  }

  Future<void> _loadCities(int provinceId) async {
    setState(() => _loading = true);
    final list =
        await ShippingService.instance.fetchCities(provinceId: provinceId);
    if (!mounted) return;
    setState(() {
      _cities = list;
      _loading = false;
    });
  }

  Future<void> _loadDistricts(int cityId) async {
    setState(() => _loading = true);
    final list = await ShippingService.instance.fetchDistricts(cityId);
    if (!mounted) return;
    setState(() {
      _districts = list;
      _loading = false;
    });
  }

  Future<void> _loadPostalCodes(
    String districtName,
    String cityName,
    int? cityId,
  ) async {
    setState(() => _loading = true);
    final res = await ShippingService.instance.fetchPostalCodes(
      districtName: districtName,
      cityName: cityName,
      cityId: cityId,
    );
    if (!mounted) return;
    final items = res['items'];
    final defaultCode = res['default_postal_code']?.toString();
    setState(() {
      if (items is List) {
        final seenCodes = <String>{};
        final deduped = <Map<String, dynamic>>[];
        for (final item in items.whereType<Map>()) {
          final map = Map<String, dynamic>.from(item);
          final code = (map['postal_code'] ?? map['zip_code'] ?? '')
              .toString()
              .trim();
          if (code.isEmpty || seenCodes.add(code)) {
            deduped.add(map);
          }
        }
        _postalCodes = deduped;
      } else {
        _postalCodes = [];
      }
      if (defaultCode != null &&
          defaultCode.isNotEmpty &&
          _selectedPostalCode == null) {
        _selectedPostalCode = defaultCode;
        _manualPostalController.text = defaultCode;
      }
      _loading = false;
    });
  }

  void _finish() {
    final postal = _selectedPostalCode?.trim().isNotEmpty == true
        ? _selectedPostalCode!.trim()
        : _manualPostalController.text.trim();
    if (_selectedProvince != null &&
        _selectedProvinceId != null &&
        _selectedCity != null &&
        _selectedCityId != null &&
        _selectedDistrict != null &&
        postal.isNotEmpty) {
      Navigator.pop(
        context,
        RegionSelectionResult(
          province: _selectedProvince!,
          provinceId: _selectedProvinceId!,
          city: _selectedCity!,
          cityId: _selectedCityId!,
          district: _selectedDistrict!,
          districtId: _selectedDistrictId,
          postalCode: postal,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchController.text.trim().toLowerCase();
    return Container(
      height: MediaQuery.of(context).size.height * 0.78,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 10, 8),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Pilih Wilayah Pengiriman',
                        style: GoogleFonts.outfit(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textMain,
                        ),
                      ),
                      Text(
                        'Provinsi, Kota, Kecamatan, Kode Pos',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11,
                          color: AppTheme.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded, size: 20),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: Color(0xFFECE4D8)),

          // Step Tabs
          Container(
            color: const Color(0xFFFAF7F2),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(
              children: [
                _buildTabItem(0, 'Provinsi', _selectedProvince),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 16,
                  color: Colors.black26,
                ),
                _buildTabItem(
                  1,
                  'Kota',
                  _selectedCity,
                  enabled: _selectedProvinceId != null,
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 16,
                  color: Colors.black26,
                ),
                _buildTabItem(
                  2,
                  'Kecamatan',
                  _selectedDistrict,
                  enabled: _selectedCityId != null,
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 16,
                  color: Colors.black26,
                ),
                _buildTabItem(
                  3,
                  'Kode Pos',
                  _selectedPostalCode,
                  enabled: _selectedDistrict != null,
                ),
              ],
            ),
          ),

          // Search Field (tabs 0, 1, 2)
          if (_activeTab < 3)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
              child: TextField(
                controller: _searchController,
                onChanged: (_) => setState(() {}),
                style: GoogleFonts.plusJakartaSans(fontSize: 13),
                decoration: InputDecoration(
                  hintText: _activeTab == 0
                      ? 'Cari nama provinsi...'
                      : _activeTab == 1
                          ? 'Cari nama kota / kabupaten...'
                          : 'Cari nama kecamatan...',
                  prefixIcon: const Icon(Icons.search, size: 18),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear, size: 16),
                          onPressed: () {
                            _searchController.clear();
                            setState(() {});
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: const Color(0xFFF9F7F4),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: Color(0xFFECE4D8)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: Color(0xFFECE4D8)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: AppTheme.primaryDark),
                  ),
                ),
              ),
            ),

          // Content List
          Expanded(
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(
                      color: AppTheme.primaryDark,
                      strokeWidth: 2,
                    ),
                  )
                : _buildTabContent(query),
          ),
        ],
      ),
    );
  }

  Widget _buildTabItem(
    int tabIndex,
    String title,
    String? value, {
    bool enabled = true,
  }) {
    final isActive = _activeTab == tabIndex;
    final hasValue = value != null && value.isNotEmpty;
    return Expanded(
      child: GestureDetector(
        onTap: enabled
            ? () {
                _searchController.clear();
                setState(() => _activeTab = tabIndex);
              }
            : null,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: isActive ? AppTheme.primaryDark : Colors.transparent,
                width: 2,
              ),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                textAlign: TextAlign.center,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 11,
                  fontWeight: isActive ? FontWeight.w700 : FontWeight.w600,
                  color: isActive
                      ? AppTheme.primaryDark
                      : enabled
                          ? (hasValue ? AppTheme.textMain : AppTheme.textMuted)
                          : Colors.black26,
                ),
              ),
              if (hasValue)
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 9,
                    color: const Color(0xFF8C6226),
                    fontWeight: FontWeight.w500,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTabContent(String query) {
    final cleanQuery = query.replaceAll(RegExp(r'[\s\-_.]+'), '').toLowerCase();
    switch (_activeTab) {
      case 0: // Provinsi
        final list = _provinces.where((p) {
          final name = (p['province'] ?? '').toString().toLowerCase();
          final cleanName = name.replaceAll(RegExp(r'[\s\-_.]+'), '').toLowerCase();
          return query.isEmpty ||
              name.contains(query) ||
              (cleanQuery.isNotEmpty && cleanName.contains(cleanQuery));
        }).toList();
        if (list.isEmpty) {
          return const Center(
            child: Text('Tidak ada provinsi yang cocok.'),
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          itemCount: list.length,
          separatorBuilder: (_, _) =>
              const Divider(height: 1, color: Color(0xFFF1EBE4)),
          itemBuilder: (context, i) {
            final item = list[i];
            final name = (item['province'] ?? '').toString();
            final id = int.tryParse(item['province_id']?.toString() ?? '') ?? 0;
            final isSelected = _selectedProvinceId == id;
            return ListTile(
              dense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 8),
              title: Text(
                name,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected ? AppTheme.primaryDark : AppTheme.textMain,
                ),
              ),
              trailing: isSelected
                  ? const Icon(
                      Icons.check,
                      size: 18,
                      color: Color(0xFF8C6226),
                    )
                  : null,
              onTap: () {
                setState(() {
                  _selectedProvince = name;
                  _selectedProvinceId = id;
                  _selectedCity = null;
                  _selectedCityId = null;
                  _selectedDistrict = null;
                  _selectedDistrictId = null;
                  _selectedPostalCode = null;
                  _activeTab = 1;
                });
                _searchController.clear();
                _loadCities(id);
              },
            );
          },
        );

      case 1: // Kota
        final list = _cities.where((c) {
          final type = (c['type'] ?? '').toString();
          final name = (c['city_name'] ?? '').toString();
          final fullName = '$type $name'.toLowerCase();
          final cleanFull = fullName.replaceAll(RegExp(r'[\s\-_.]+'), '').toLowerCase();
          final cleanName = name.replaceAll(RegExp(r'[\s\-_.]+'), '').toLowerCase();
          return query.isEmpty ||
              fullName.contains(query) ||
              name.toLowerCase().contains(query) ||
              (cleanQuery.isNotEmpty &&
                  (cleanFull.contains(cleanQuery) || cleanName.contains(cleanQuery)));
        }).toList();
        if (list.isEmpty) {
          return const Center(
            child: Text('Tidak ada kota yang cocok.'),
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          itemCount: list.length,
          separatorBuilder: (_, _) =>
              const Divider(height: 1, color: Color(0xFFF1EBE4)),
          itemBuilder: (context, i) {
            final item = list[i];
            final type = (item['type'] ?? '').toString();
            final name = (item['city_name'] ?? '').toString();
            final fullName = type.isNotEmpty ? '$type $name' : name;
            final id = int.tryParse(item['city_id']?.toString() ?? '') ?? 0;
            final isSelected = _selectedCityId == id;
            return ListTile(
              dense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 8),
              title: Text(
                fullName,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected ? AppTheme.primaryDark : AppTheme.textMain,
                ),
              ),
              trailing: isSelected
                  ? const Icon(
                      Icons.check,
                      size: 18,
                      color: Color(0xFF8C6226),
                    )
                  : null,
              onTap: () {
                setState(() {
                  _selectedCity = fullName;
                  _selectedCityId = id;
                  _selectedDistrict = null;
                  _selectedDistrictId = null;
                  _selectedPostalCode = null;
                  _manualPostalController.clear();
                  _activeTab = 2;
                });
                _searchController.clear();
                _loadDistricts(id);
              },
            );
          },
        );

      case 2: // Kecamatan
        final list = _districts.where((d) {
          final name = (d['district_name'] ?? '').toString().toLowerCase();
          final cleanName = name.replaceAll(RegExp(r'[\s\-_.]+'), '').toLowerCase();
          return query.isEmpty ||
              name.contains(query) ||
              (cleanQuery.isNotEmpty && cleanName.contains(cleanQuery));
        }).toList();

        return Column(
          children: [
            Expanded(
              child: list.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text(
                              'Kecamatan tidak ditemukan di daftar.',
                              style: TextStyle(fontSize: 12),
                            ),
                            const SizedBox(height: 10),
                            TextField(
                              controller: _manualDistrictController,
                              style: GoogleFonts.plusJakartaSans(fontSize: 13),
                              decoration: inputDecoration(
                                hint: 'Ketik nama kecamatan manual...',
                              ),
                            ),
                            const SizedBox(height: 8),
                            FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: AppTheme.primaryDark,
                              ),
                              onPressed: () {
                                final text =
                                    _manualDistrictController.text.trim();
                                if (text.isNotEmpty) {
                                  setState(() {
                                    _selectedDistrict = text;
                                    _selectedDistrictId = null;
                                    _activeTab = 3;
                                  });
                                  _loadPostalCodes(
                                    text,
                                    _selectedCity ?? '',
                                    _selectedCityId,
                                  );
                                }
                              },
                              child: const Text('Gunakan Kecamatan Ini'),
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      itemCount: list.length,
                      separatorBuilder: (_, _) =>
                          const Divider(height: 1, color: Color(0xFFF1EBE4)),
                      itemBuilder: (context, i) {
                        final item = list[i];
                        final name = (item['district_name'] ?? '').toString();
                        final id = int.tryParse(
                          item['district_id']?.toString() ?? '',
                        );
                        final isSelected = _selectedDistrict == name;
                        return ListTile(
                          dense: true,
                          contentPadding:
                              const EdgeInsets.symmetric(horizontal: 8),
                          title: Text(
                            name,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 13,
                              fontWeight:
                                  isSelected ? FontWeight.w700 : FontWeight.w500,
                              color: isSelected
                                  ? AppTheme.primaryDark
                                  : AppTheme.textMain,
                            ),
                          ),
                          trailing: isSelected
                              ? const Icon(
                                  Icons.check,
                                  size: 18,
                                  color: Color(0xFF8C6226),
                                )
                              : null,
                          onTap: () {
                            setState(() {
                              _selectedDistrict = name;
                              _selectedDistrictId = id;
                              _activeTab = 3;
                            });
                            _searchController.clear();
                            _loadPostalCodes(
                              name,
                              _selectedCity ?? '',
                              _selectedCityId,
                            );
                          },
                        );
                      },
                    ),
            ),
          ],
        );

      case 3: // Kode Pos
        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Pilih Kode Pos untuk area ${_selectedDistrict ?? ""}:',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textMain,
                ),
              ),
              const SizedBox(height: 10),
              if (_postalCodes.isNotEmpty)
                Expanded(
                  child: GridView.builder(
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 8,
                      mainAxisSpacing: 8,
                      childAspectRatio: 2.2,
                    ),
                    itemCount: _postalCodes.length,
                    itemBuilder: (context, i) {
                      final item = _postalCodes[i];
                      final code =
                          (item['postal_code'] ?? item['zip_code'] ?? '')
                              .toString();
                      final isSelected = _selectedPostalCode == code;
                      return InkWell(
                        onTap: () {
                          setState(() {
                            _selectedPostalCode = code;
                            _manualPostalController.text = code;
                          });
                          _finish();
                        },
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? const Color(0xFFFAF3EA)
                                : Colors.white,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: isSelected
                                  ? AppTheme.primaryDark
                                  : const Color(0xFFECE4D8),
                              width: isSelected ? 1.5 : 1,
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                code,
                                style: GoogleFonts.spaceMono(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: isSelected
                                      ? const Color(0xFF8C6226)
                                      : AppTheme.textMain,
                                ),
                              ),

                            ],
                          ),
                        ),
                      );
                    },
                  ),
                )
              else
                Expanded(
                  child: Center(
                    child: Text(
                      'Masukkan 5 digit kode pos di bawah ini:',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        color: AppTheme.textMuted,
                      ),
                    ),
                  ),
                ),
              const Divider(color: Color(0xFFECE4D8)),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _manualPostalController,
                      keyboardType: TextInputType.number,
                      maxLength: 5,
                      style: GoogleFonts.spaceMono(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                      decoration: InputDecoration(
                        counterText: '',
                        hintText: 'Kode Pos (5 digit)',
                        filled: true,
                        fillColor: const Color(0xFFF9F7F4),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide:
                              const BorderSide(color: Color(0xFFECE4D8)),
                        ),
                      ),
                      onChanged: (val) {
                        _selectedPostalCode = val;
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppTheme.primaryDark,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onPressed: () {
                      if (_manualPostalController.text.trim().isNotEmpty) {
                        _selectedPostalCode =
                            _manualPostalController.text.trim();
                        _finish();
                      }
                    },
                    child: const Text('Selesai'),
                  ),
                ],
              ),
            ],
          ),
        );

      default:
        return const SizedBox.shrink();
    }
  }
}


