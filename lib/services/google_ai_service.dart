import 'package:google_generative_ai/google_generative_ai.dart';

class GoogleAIService {
  static const String _apiKey = 'AIzaSyDXniCyobdXqyU6b_7Av0C8RkOAA9NnZSo';
  static const List<String> _modelCandidates = [
    'gemini-2.0-flash',
    'gemini-2.0-flash-lite',
    'gemini-1.5-flash-8b',
    'gemini-1.5-flash-latest',
    'gemini-1.5-flash',
    'gemini-1.5-pro-latest',
    'gemini-1.5-pro',
  ];

  late final GenerativeModel _model;
  late ChatSession _chatSession;
  int _currentModelIndex = 0;

  GoogleAIService() {
    _initializeModel();
  }

  void _initializeModel([int modelIndex = 0]) {
    _currentModelIndex = modelIndex;
    _model = GenerativeModel(
      model: _modelCandidates[_currentModelIndex],
      apiKey: _apiKey,
    );
    _chatSession = _model.startChat();
  }

  bool _isModelUnavailableError(Object error) {
    final msg = error.toString().toLowerCase();
    return msg.contains('is not found for api version') ||
        msg.contains('not supported for generatecontent') ||
        msg.contains('models/') && msg.contains('not found');
  }

  bool _isQuotaExceededError(Object error) {
    final msg = error.toString().toLowerCase();
    return msg.contains('quota') ||
        msg.contains('exceeded') ||
        msg.contains('rate_limit') ||
        msg.contains('rate limit');
  }

  Future<T> _runWithModelFallback<T>(Future<T> Function() operation) async {
    Object? lastError;

    for (int i = _currentModelIndex; i < _modelCandidates.length; i++) {
      if (i != _currentModelIndex) {
        _initializeModel(i);
      }

      try {
        return await operation();
      } catch (e) {
        lastError = e;
        if (_isQuotaExceededError(e)) {
          throw Exception('QuotaExceeded: ${e.toString()}');
        }
        if (!_isModelUnavailableError(e)) {
          rethrow;
        }
      }
    }

    throw lastError ??
        Exception('No hay modelos disponibles para esta API key.');
  }

  Future<String> sendMessage(String message) async {
    try {
      final response = await _runWithModelFallback(
        () => _chatSession.sendMessage(
          Content.text(message),
        ),
      );

      if (response.text != null && response.text!.isNotEmpty) {
        return response.text!;
      }
      return 'No se pudo obtener una respuesta.';
    } catch (e) {
      final err = e.toString().toLowerCase();
      if (err.contains('quota') ||
          err.contains('exceeded') ||
          err.contains('quotaexceeded') ||
          err.contains('quotaexceeded:')) {
        return 'Error: Has excedido la cuota disponible para la API. Revisa tu plan/billing y límites en https://ai.google.dev/console/pricing y en https://ai.dev/rate-limit.';
      }
      return 'Error: ${e.toString()}';
    }
  }

  Future<String> getContextualResponse(
    String userQuestion,
    Map<String, dynamic> weatherData,
  ) async {
    try {
      // Crear un contexto con los datos meteorológicos
      final contextMessage = '''
Eres un asistente inteligente para una estación meteorológica llamada ENMA (Estación Meteorológica UDEC).
Tu rol es ayudar a los usuarios a entender y analizar los datos climáticos.

Datos actuales del sistema:
- Temperatura: ${weatherData['temperature'] ?? 'N/A'}°C
- Humedad: ${weatherData['humidity'] ?? 'N/A'}%
- Presión: ${weatherData['pressure'] ?? 'N/A'} hPa
- Velocidad del viento: ${weatherData['windSpeed'] ?? 'N/A'} km/h
- Dirección del viento: ${weatherData['windDirection'] ?? 'N/A'}°
- Precipitación: ${weatherData['precipitation'] ?? 'N/A'} mm

Pregunta del usuario: $userQuestion

Por favor, proporciona una respuesta clara, concisa y útil en español.
''';

      final response = await _runWithModelFallback(
        () => _model.generateContent([
          Content.text(contextMessage),
        ]),
      );

      if (response.text != null && response.text!.isNotEmpty) {
        return response.text!;
      }
      return 'No se pudo generar una respuesta.';
    } catch (e) {
      final err = e.toString().toLowerCase();
      if (err.contains('quota') ||
          err.contains('exceeded') ||
          err.contains('quotaexceeded') ||
          err.contains('quotaexceeded:')) {
        return 'Error: Has excedido la cuota disponible para la API. Revisa tu plan/billing y límites en https://ai.google.dev/console/pricing y en https://ai.dev/rate-limit.';
      }
      return 'Error: ${e.toString()}';
    }
  }

  void resetChat() {
    _chatSession = _model.startChat();
  }
}
