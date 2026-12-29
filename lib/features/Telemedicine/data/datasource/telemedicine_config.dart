const String telemedicineServerUrl = String.fromEnvironment(
  'SERVER_URL',
  defaultValue: 'http://129.151.171.241:5000',
);
const String mediaBaseUrl = String.fromEnvironment(
  'MEDIA_URL',
  defaultValue: 'https://staging.oceanichealth.com/media',
);