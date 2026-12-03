import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../data/profile_store.dart';
import '../../utils/responsive.dart';
import 'profil_shared_widgets.dart';

class DataDiriScreen extends StatelessWidget {
  const DataDiriScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final profile = ProfileStore.instance;
    return AnimatedBuilder(
      animation: profile,
      builder: (context, _) => SubpageScaffold(
        title: 'Data Diri',
        child: ListView(
          padding: EdgeInsets.all(Responsive.of(context).pagePaddingH),
          children: [
            InfoRow(label: 'Nama Lengkap', value: profile.name),
            InfoRow(label: 'Email', value: profile.email),
            InfoRow(label: 'Nomor Telepon', value: profile.phone),
            InfoRow(
              label: 'Tanggal Lahir',
              value: formatDate(profile.birthDate),
            ),
            InfoRow(label: 'Jenis Kelamin', value: profile.gender),
            const SizedBox(height: 16),
            primaryButton(
              label: 'Edit Data Diri',
              onPressed: () => context.push('/profil/edit'),
            ),
          ],
        ),
      ),
    );
  }
}


