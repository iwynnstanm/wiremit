import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:cryptography/cryptography.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path_provider/path_provider.dart';

class SecureKycStorage {
  static const _keySlot = 'wiremit_kyc_aes_gcm_key';
  final FlutterSecureStorage _storage;
  final AesGcm _aesGcm = AesGcm.with256bits();
  final List<File> _files = [];

  SecureKycStorage({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  Future<SecretKey> _obtainKey() async {
    final existing = await _storage.read(key: _keySlot);
    if (existing != null) {
      return SecretKey(base64Decode(existing));
    }
    final key = await _aesGcm.newSecretKey();
    final bytes = await key.extractBytes();
    await _storage.write(key: _keySlot, value: base64Encode(bytes));
    return key;
  }

  Future<String> encryptAndSave(Uint8List bytes, String label) async {
    final key = await _obtainKey();
    final box = await _aesGcm.encrypt(bytes, secretKey: key);
    final dir = await getTemporaryDirectory();
    final out = File('${dir.path}/kyc_${label}_${DateTime.now().microsecondsSinceEpoch}.enc');
    await out.writeAsBytes(box.concatenation(), flush: true);
    _files.add(out);
    return out.path;
  }

  Future<void> wipeAll() async {
    for (final f in _files) {
      if (await f.exists()) {
        final len = await f.length();
        await f.writeAsBytes(Uint8List(len), flush: true);
        await f.delete();
      }
    }
    _files.clear();
    await _storage.delete(key: _keySlot);
  }
}
