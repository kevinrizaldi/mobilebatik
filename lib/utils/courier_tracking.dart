/// Builds the tracking URL for a courier and tracking number.
Uri? buildCourierTrackingUri(String courier, String trackingNumber) {
  final resi = trackingNumber.trim();
  if (resi.isEmpty || resi == 'Resi belum tersedia' || resi == '-') {
    return null;
  }

  final k = courier.toLowerCase();
  final url = switch (true) {
    _ when k.contains('jne') => 'https://www.jne.co.id/tracking-package',
    _ when k.contains('j&t') || k.contains('jnt') => 'https://www.jet.co.id/track',
    _ when k.contains('sicepat') => 'https://www.sicepat.com/checkAwb',
    _ when k.contains('pos') => 'https://www.posindonesia.co.id/id/tracking',
    _ when k.contains('tiki') => 'https://www.tiki.id/id/track',
    _ when k.contains('anteraja') => 'https://anteraja.id/tracking',
    _ when k.contains('ninja') => 'https://www.ninjaxpress.co/id-id/tracking',
    _ when k.contains('id express') || k.contains('idx') =>
      'https://idexpress.com/tracking/',
    _ => 'https://cekresi.com/?noresi=${Uri.encodeComponent(resi)}',
  };

  return Uri.tryParse(url);
}
