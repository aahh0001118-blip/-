const String apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'https://qitaa-api.onrender.com',
);

const Duration apiTimeout = Duration(seconds: 20);
