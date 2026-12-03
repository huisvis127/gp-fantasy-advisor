import 'package:flutter_test/flutter_test.dart';
import 'package:gp_fantasy_advisor/ui/screens/login/fantasy_webview_origin.dart';

void main() {
  test('accepts only HTTPS on the exact official Fantasy host', () {
    expect(isOfficialFantasyOrigin('https://fantasy.formula1.com/'), isTrue);
    expect(isOfficialFantasyOrigin('http://fantasy.formula1.com/'), isFalse);
    expect(
      isOfficialFantasyOrigin('https://fakefantasy.formula1.com/'),
      isFalse,
    );
    expect(
      isOfficialFantasyOrigin('https://fantasy.formula1.com.attacker.test/'),
      isFalse,
    );
    expect(isOfficialFantasyOrigin(null), isFalse);
  });
}
