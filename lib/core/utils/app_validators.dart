class AppValidators {
  static double? parsePrice(String? value) {
    if (value == null) return null;
    final normalized = value.trim().replaceAll(',', '.');
    return double.tryParse(normalized);
  }

  static String? Function(String?) required(String message) {
    return (String? value) {
      if (value == null || value.trim().isEmpty) {
        return message;
      }
      return null;
    };
  }

  static String? Function(String?) price({
    required String requiredMessage,
    required String invalidMessage,
    required String negativeMessage,
  }) {
    return (String? value) {
      if (value == null || value.trim().isEmpty) {
        return requiredMessage;
      }
      final parsed = parsePrice(value);
      if (parsed == null) {
        return invalidMessage;
      }
      if (parsed < 0) {
        return negativeMessage;
      }
      return null;
    };
  }

  static String? Function(String?) optionalPrice({
    required String invalidMessage,
    required String negativeMessage,
  }) {
    return (String? value) {
      if (value == null || value.trim().isEmpty) {
        return null;
      }
      final parsed = parsePrice(value);
      if (parsed == null) {
        return invalidMessage;
      }
      if (parsed < 0) {
        return negativeMessage;
      }
      return null;
    };
  }

  static String? Function(String?) stock({
    required String requiredMessage,
    required String invalidMessage,
    bool allowDecimal = false,
  }) {
    return (String? value) {
      if (value == null || value.trim().isEmpty) {
        return requiredMessage;
      }
      if (allowDecimal) {
        final parsed = parsePrice(value);
        if (parsed == null || parsed < 0) {
          return invalidMessage;
        }
        return null;
      }
      final parsed = int.tryParse(value.trim());
      if (parsed == null || parsed < 0) {
        return invalidMessage;
      }
      return null;
    };
  }
}
