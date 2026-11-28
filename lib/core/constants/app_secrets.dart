class AppSecrets {
  // Supabase
  static const String supabaseUrl =
      'https://qqvwozjwzngxfidvdfeu.supabase.co';

  // Supabase "anon" key (publishable). Ensure your Storage bucket rules allow uploads.
  static const String supabaseAnonKey =
      'sb_publishable_W3ZTyDCzz5SQ2UjYxBjuiQ_sQ_LcE0O';

  /// Supabase Storage bucket for PDF uploads (must exist in Supabase dashboard).
  static const String supabasePdfBucket = 'note-files';

  // Gemini
  // TODO: Put your Gemini API key here.
  static const String geminiApiKey = 'AIzaSyBTKnSCk-f2fESu5Z9x6CL0TsPa5qajJa4';
}

