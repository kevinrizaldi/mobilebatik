import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../data/profile_store.dart';
import '../../services/api_client.dart';
import '../../services/profile_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/responsive.dart';
import 'profil_shared_widgets.dart';

class EditProfilScreen extends StatefulWidget {
  const EditProfilScreen({super.key});

  @override
  State<EditProfilScreen> createState() => _EditProfilScreenState();
}

class _EditProfilScreenState extends State<EditProfilScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;
  late final TextEditingController _birthDateController;
  late String _gender;
  DateTime? _birthDate;

  @override
  void initState() {
    super.initState();
    final profile = ProfileStore.instance;
    _nameController = TextEditingController(text: profile.name);
    _emailController = TextEditingController(text: profile.email);
    _phoneController = TextEditingController(text: profile.phone);
    _birthDate = profile.birthDate;
    _birthDateController = TextEditingController(
      text: formatDate(profile.birthDate),
    );
    String? initialGender;
    if (profile.gender.isNotEmpty &&
        (profile.gender == 'Laki-laki' || profile.gender == 'Perempuan')) {
      initialGender = profile.gender;
    }
    _gender = initialGender ?? 'Laki-laki';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _birthDateController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);
    return SubpageScaffold(
      title: 'Edit Data Diri',
      child: Form(
        key: _formKey,
        child: ListView(
          padding: EdgeInsets.all(r.pagePaddingH),
          children: [
            _formField(
              'Nama Lengkap',
              _nameController,
              validator: (value) => requiredField(value, 'Nama lengkap'),
            ),
            _formField(
              'Email',
              _emailController,
              keyboardType: TextInputType.emailAddress,
              validator: (value) => requiredField(value, 'Email'),
            ),
            _formField(
              'Nomor Telepon',
              _phoneController,
              keyboardType: TextInputType.phone,
              validator: (value) {
                final req = requiredField(value, 'Nomor telepon');
                if (req != null) return req;
                final trimmed = value!.trim();
                if (!RegExp(r'^(\+62|62|08)[0-9]{8,13}$').hasMatch(trimmed)) {
                  return 'Nomor telepon harus diawali 08 atau +62 (10-15 digit)';
                }
                return null;
              },
            ),
            Text('Tanggal Lahir', style: fieldLabelStyle()),
            const SizedBox(height: 6),
            TextFormField(
              controller: _birthDateController,
              readOnly: true,
              onTap: _selectBirthDate,
              decoration: inputDecoration(
                hint: 'Pilih tanggal lahir',
                suffix: const Icon(Icons.calendar_month_outlined, size: 18),
              ),
            ),
            const SizedBox(height: 14),
            Text('Jenis Kelamin', style: fieldLabelStyle()),
            const SizedBox(height: 6),
            DropdownButtonFormField<String>(
              initialValue: _gender,
              decoration: inputDecoration(),
              items: const ['Laki-laki', 'Perempuan']
                  .map(
                    (value) =>
                        DropdownMenuItem(value: value, child: Text(value)),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) setState(() => _gender = value);
              },
            ),
            const SizedBox(height: 24),
            primaryButton(label: 'Simpan Perubahan', onPressed: _save),
          ],
        ),
      ),
    );
  }

  Widget _formField(
    String label,
    TextEditingController controller, {
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: fieldLabelStyle()),
          const SizedBox(height: 6),
          TextFormField(
            controller: controller,
            keyboardType: keyboardType,
            validator: validator,
            decoration: inputDecoration(),
          ),
        ],
      ),
    );
  }

  Future<void> _selectBirthDate() async {
    final now = DateTime.now();
    final selected = await showDatePicker(
      context: context,
      initialDate: _birthDate ?? DateTime(now.year - 20),
      firstDate: DateTime(1940),
      lastDate: now,
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(primary: AppTheme.primaryDark),
        ),
        child: child!,
      ),
    );
    if (selected != null) {
      setState(() {
        _birthDate = selected;
        _birthDateController.text = formatDate(selected);
      });
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final phone = _phoneController.text.trim();
    final tanggalLahirFormatted = _birthDate != null
        ? '${_birthDate!.year}-${_birthDate!.month.toString().padLeft(2, '0')}-${_birthDate!.day.toString().padLeft(2, '0')}'
        : null;

    ProfileStore.instance.updateProfile(
      name: name,
      email: email,
      phone: phone,
      birthDate: _birthDate,
      gender: _gender,
    );

    try {
      final token = await ApiClient.instance.getToken();
      if (token != null && token.isNotEmpty) {
        await ProfileService.instance.updateProfile(
          name: name,
          email: email,
          phone: phone,
          jenisKelamin: _gender,
          tanggalLahir: tanggalLahirFormatted,
        );
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Data diri berhasil diperbarui'),
            backgroundColor: Color(0xFF2E7D32),
          ),
        );
        context.pop();
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: AppTheme.errorRed),
      );
    }
  }
}


