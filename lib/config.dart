const String apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'https://YOUR-SERVER.onrender.com',
);

const Duration apiTimeout = Duration(seconds: 20);
