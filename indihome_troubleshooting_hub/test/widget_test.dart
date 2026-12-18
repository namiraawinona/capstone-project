import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:indihome_troubleshooting_hub/main.dart';

class _TestHttpOverrides extends HttpOverrides {
  static final Uint8List _transparentPng = Uint8List.fromList(<int>[
    0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
    0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
    0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
    0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
    0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
    0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
  ]);

  @override
  HttpClient createHttpClient(SecurityContext? context) => _FakeHttpClient(_transparentPng);
}

class _FakeHttpClient implements HttpClient {
  _FakeHttpClient(this._bytes);
  final Uint8List _bytes;
  @override
  bool autoUncompress = true;

  @override
  Future<HttpClientRequest> getUrl(Uri url) async => _FakeRequest(_bytes);
  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) async => _FakeRequest(_bytes);
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeRequest implements HttpClientRequest {
  _FakeRequest(this._bytes);
  final Uint8List _bytes;
  @override
  final HttpHeaders headers = _FakeHeaders();
  @override
  Future<HttpClientResponse> close() async => _FakeResponse(_bytes);
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeHeaders implements HttpHeaders {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeResponse extends Stream<List<int>> implements HttpClientResponse {
  _FakeResponse(this._bytes);
  final Uint8List _bytes;
  @override
  int get statusCode => 200;
  @override
  int get contentLength => _bytes.length;
  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;
  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) =>
      Stream<List<int>>.value(_bytes).listen(
        onData,
        onError: onError,
        onDone: onDone,
        cancelOnError: cancelOnError,
      );
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('Login screen enforces constraints, removes 188 box, and opens INDICARE',
      (WidgetTester tester) async {
    HttpOverrides.global = _TestHttpOverrides();
    addTearDown(() => HttpOverrides.global = null);

    await tester.pumpWidget(const IndiHomeTroubleshootingApp());

    // Brand and logo rendered, bottom 188 emergency box removed
    expect(find.text('IndiHome'), findsOneWidget);
    expect(find.text('Kendala Akses Akun?'), findsNothing);
    expect(find.text('188'), findsNothing);

    // Password helper caption visible under password field
    expect(
      find.text('Minimal 8 karakter, berupa kombinasi huruf dan angka.'),
      findsOneWidget,
    );

    // Username enforces digits only and max 12 digits
    final fields = find.byType(TextField);
    expect(fields, findsNWidgets(2));
    await tester.enterText(fields.at(0), '');
    await tester.enterText(fields.at(0), 'abc123456789012345');
    await tester.pump();
    final usernameCtrl = tester.widget<TextField>(fields.at(0)).controller!;
    expect(usernameCtrl.text, '123456789012');

    // Invalid password (no digits / < 8 chars) is rejected
    await tester.enterText(fields.at(1), 'abcdefg');
    await tester.tap(find.text('Masuk Sekarang'));
    await tester.pump();
    expect(find.text('Kata sandi minimal 8 karakter.'), findsWidgets);

    await tester.enterText(fields.at(1), 'abcdefgh');
    await tester.tap(find.text('Masuk Sekarang'));
    await tester.pump();
    expect(
      find.text('Kata sandi harus berupa kombinasi huruf dan angka.'),
      findsWidgets,
    );

    // Valid login transitions to MainNavigationScreen with INDICARE chatbot
    await tester.enterText(fields.at(1), 'password123');
    await tester.tap(find.text('Masuk Sekarang'));
    await tester.pumpAndSettle();

    expect(find.text('INDICARE'), findsOneWidget);
    expect(find.text('Halo Indi'), findsNothing);

    // Tap INDICARE tab to verify chatbot screen title
    await tester.tap(find.text('INDICARE'));
    await tester.pumpAndSettle();
    expect(find.text('INDICARE'), findsNWidgets(2));
  });
}
