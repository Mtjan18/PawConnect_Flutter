import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseConfig {
  static const String url = '';
  static const String publishableKey = 'sb_pB';

  static Future<void> init() async {
    await Supabase.initialize(
      url: url,
      publishableKey: publishableKey,
    );
  }
}

SupabaseClient get supabase => Supabase.instance.client;