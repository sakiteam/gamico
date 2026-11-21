import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:material_ui/material_ui.dart';

class TimeZoneService {
  static String timeZone = "Africa/Abidjan";

  static Future<void> initTimeZone() async {
    try {
      timeZone = (await FlutterTimezone.getLocalTimezone()).identifier;
    } catch (e) {
      debugPrint("$e");
    }
  }
}
