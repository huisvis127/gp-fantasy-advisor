bool isOfficialFantasyOrigin(String? url) {
  final uri = Uri.tryParse(url ?? '');
  return uri?.scheme == 'https' && uri?.host == 'fantasy.formula1.com';
}
