import 'dart:convert';
import 'package:http/http.dart' as http;

class FrotaApi {
  final String scriptUrl;
  FrotaApi(this.scriptUrl);

  Future<bool> enviarCorrida(Map<String, dynamic> dados) async {
    final res = await http.post(
      Uri.parse(scriptUrl),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode(dados),
    );
    return res.statusCode == 200 || res.statusCode == 302;
  }
}
