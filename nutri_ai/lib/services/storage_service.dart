import 'dart:io';
import 'package:firebase_storage/firebase_storage.dart';

class StorageService {
  final _storage = FirebaseStorage.instance;

  Future<String> uploadReport(File file, String userId) async {
    final ref = _storage.ref().child(
      'reports/$userId/${DateTime.now().millisecondsSinceEpoch}.pdf',
    );
    await ref.putFile(file);
    return await ref.getDownloadURL();
  }
}
