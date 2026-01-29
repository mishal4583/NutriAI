import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

class ApiService {
  // ✅ LOCAL IP BACKEND (NO NGROK)
  static const String baseUrl = "http://127.0.0.1:5000";

  static Future<Map<String, dynamic>> uploadReport(XFile pickedFile) async {
    final uri = Uri.parse("$baseUrl/upload_report");
    final request = http.MultipartRequest('POST', uri);

    final bytes = await pickedFile.readAsBytes();
    request.files.add(
      http.MultipartFile.fromBytes('file', bytes, filename: pickedFile.name),
    );

    final response = await request.send();
    final body = await response.stream.bytesToString();

    if (response.statusCode != 200) {
      return {"error": "Upload failed", "details": body};
    }

    return json.decode(body);
  }
}
