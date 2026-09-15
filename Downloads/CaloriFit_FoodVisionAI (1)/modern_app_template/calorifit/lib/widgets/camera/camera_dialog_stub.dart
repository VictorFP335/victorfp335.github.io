import 'dart:typed_data';
import 'package:flutter/material.dart';

Future<Uint8List?> showWebCameraDialog(BuildContext context) async {
  // Em plataformas não-web, a câmera é acessada nativamente via ImagePicker
  return null;
}
