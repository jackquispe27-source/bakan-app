class Env {
  static const String supabaseUrl = 'https://zipnmhmfavreuusdlhhx.supabase.co';
  static const String supabaseAnonKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InppcG5taG1mYXZyZXV1c2RsaGh4Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjUyNDAyNzksImV4cCI6MjA4MDgxNjI3OX0.1hl9UKuZ7rCJ3IRZo5hxIE3woETDjPfC1f-Xm9TNci0';

  // List of emails authorized to access admin panel
  static const List<String> adminEmails = [
    'admin@bakan.com', 
    'jack@bakan.com', // Adding potentially the user's email if needed, can serve as example
  ];
}
