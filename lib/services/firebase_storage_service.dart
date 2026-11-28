import 'dart:io';

import 'package:firebase_storage/firebase_storage.dart';

class FirebaseStorageService {
  final FirebaseStorage _storage;

  FirebaseStorageService({FirebaseStorage? storage})
      : _storage = storage ?? FirebaseStorage.instance;

  Future<String> uploadPdfFile({
    required String uid,
    required File file,
    required String category,
  }) async {
    final filename = file.uri.pathSegments.last;
    final ref = _storage
        .ref()
        .child('notes/$uid/$category/${DateTime.now().millisecondsSinceEpoch}_$filename');

    await ref.putFile(file);
    return ref.getDownloadURL();
  }
}

