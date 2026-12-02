import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobilebatik/data/profile_store.dart';
import 'package:mobilebatik/screens/profil_screen.dart';
import 'package:mobilebatik/services/api_client.dart';
import 'package:shared_preferences/shared_preferences.dart';

Uint8List _avatarImage() => base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
);

class _FakeImagePicker extends ImagePicker {
  @override
  Future<XFile?> pickImage({
    required ImageSource source,
    double? maxWidth,
    double? maxHeight,
    int? imageQuality,
    CameraDevice preferredCameraDevice = CameraDevice.rear,
    bool requestFullMetadata = true,
  }) async {
    return XFile.fromData(_avatarImage(), name: 'avatar.png');
  }
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await ApiClient.instance.setToken(null);
    ProfileStore.instance
      ..name = 'Hamzah Ahmad'
      ..clearPhoto();
  });

  testWidgets('memilih foto profil dan menghapusnya kembali ke inisial', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(home: ProfilScreen(imagePicker: _FakeImagePicker())),
    );
    await tester.pump();

    expect(find.text('HA'), findsOneWidget);
    expect(find.text('Hapus foto'), findsNothing);

    await tester.tap(find.byTooltip('Ubah foto profil'));
    await tester.pump();

    expect(find.text('Hapus foto'), findsOneWidget);
    expect(
      tester
          .widget<CircleAvatar>(find.byType(CircleAvatar).first)
          .backgroundImage,
      isA<MemoryImage>(),
    );

    await tester.tap(find.text('Hapus foto'));
    await tester.pump();

    expect(ProfileStore.instance.photoBytes, isNull);
    expect(find.text('HA'), findsOneWidget);
    expect(find.text('Hapus foto'), findsNothing);
  });
}
