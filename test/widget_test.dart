import 'package:flutter_test/flutter_test.dart';
import 'package:litmatch_algoritma/main.dart';

void main() {
  test('katalog simbol Litmatch berisi delapan simbol', () {
    expect(symbols, hasLength(8));
    expect(symbols.map((item) => item.id).toSet(), hasLength(8));
  });
}
