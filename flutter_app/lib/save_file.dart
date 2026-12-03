import 'dart:typed_data';
import 'save_file_io.dart' if (dart.library.js_interop) 'save_file_web.dart' as impl;

/// Saves/shares bytes as a file. Web: browser download. Android: share sheet
/// (Save to Files, Drive, WhatsApp, email...).
Future<void> saveFile(Uint8List bytes, String name, String mime) => impl.saveFile(bytes, name, mime);
