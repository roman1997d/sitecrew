import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.dark);
  try {
    await GoogleFonts.pendingFonts([
      GoogleFonts.syne(fontWeight: FontWeight.w700),
      GoogleFonts.outfit(fontWeight: FontWeight.w500),
      GoogleFonts.outfit(fontWeight: FontWeight.w600),
    ]).timeout(const Duration(seconds: 4));
  } catch (_) {}
  runApp(const SiteCrewDeskApp());
}
