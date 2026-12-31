import 'package:edusync/core/l10n.dart';
import 'package:edusync/state/app_state.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(() => app.setLanguage('English'));

  test('tr returns English key unchanged by default', () {
    app.setLanguage('English');
    expect(tr('Sign in'), 'Sign in');
    expect(tr('Saved on this phone'), 'Saved on this phone');
  });

  test('tr translates to Bahasa Melayu, Chinese, and Tamil', () {
    app.setLanguage('Bahasa Melayu');
    expect(tr('Sign in'), 'Log masuk');
    expect(tr('Saved on this phone'), 'Disimpan dalam telefon ini');
    expect(
      trArgs('Good morning, {name}', {'name': 'Cikgu Zanibah'}),
      'Selamat pagi, Cikgu Zanibah',
    );

    app.setLanguage('中文');
    expect(tr('Sign in'), '登录');
    expect(tr('Saved on this phone'), '已保存在本机');

    app.setLanguage('தமிழ்');
    expect(tr('Sign in'), 'உள்நுழைக');
    expect(tr('Saved on this phone'), 'இந்தத் தொலைபேசியில் சேமிக்கப்பட்டது');
  });
}
