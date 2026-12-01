import 'package:reactive_forms/reactive_forms.dart';

class BusinessFormValidation {
  static const String requiredTrimmed = 'requiredTrimmed';
  static const String minLengthTrimmed = 'minLengthTrimmed';
  static const String maxLengthTrimmed = 'maxLengthTrimmed';
  static const String minValue = 'minValue';
  static const String maxValue = 'maxValue';
  static const String sumMismatch = 'sumMismatch';
  static const String server = 'server';

  static Validator<dynamic> trimmedText({
    bool isRequired = false,
    int? minLength,
    int? maxLength,
  }) {
    return Validators.delegate((control) {
      final value = control.value?.toString().trim() ?? '';
      if (isRequired && value.isEmpty) {
        return {BusinessFormValidation.requiredTrimmed: true};
      }
      if (value.isEmpty) return null;
      if (minLength != null && value.length < minLength) {
        return {BusinessFormValidation.minLengthTrimmed: minLength};
      }
      if (maxLength != null && value.length > maxLength) {
        return {BusinessFormValidation.maxLengthTrimmed: maxLength};
      }
      return null;
    });
  }

  static Validator<dynamic> decimal({
    required int decimalPlaces,
    required bool isRequired,
    double? minimum,
    double? maximum,
  }) {
    return Validators.compose([
      if (isRequired) trimmedText(isRequired: true),
      Validators.number(
        allowedDecimals: decimalPlaces,
        allowNegatives: minimum == null || minimum < 0,
      ),
      Validators.delegate((control) {
        final value = control.value?.toString().trim() ?? '';
        if (value.isEmpty) return null;
        final number = double.tryParse(value);
        if (number == null) return null;
        if (minimum != null && number < minimum) {
          return {BusinessFormValidation.minValue: minimum};
        }
        if (maximum != null && number > maximum) {
          return {BusinessFormValidation.maxValue: maximum};
        }
        return null;
      }),
    ]);
  }

  static Validator<dynamic> sumEquals({
    required String firstControl,
    required String secondControl,
    required String totalControl,
    double tolerance = 0.0000001,
  }) {
    return Validators.delegate((control) {
      final parent = control.parent;
      if (parent is! FormGroup) return null;

      final first = _number(parent.control(firstControl).value);
      final second = _number(parent.control(secondControl).value);
      final total = _number(parent.control(totalControl).value);
      if (first == null || second == null || total == null) return null;

      return (first + second - total).abs() <= tolerance
          ? null
          : {BusinessFormValidation.sumMismatch: true};
    });
  }

  static Validator<dynamic> sumEqualsValue({
    required String firstControl,
    required String secondControl,
    required double total,
    double tolerance = 0.01,
  }) {
    return Validators.delegate((control) {
      final parent = control.parent;
      if (parent is! FormGroup) return null;

      final first = _number(parent.control(firstControl).value);
      final second = _number(parent.control(secondControl).value);
      if (first == null || second == null) return null;

      return (first + second - total).abs() <= tolerance
          ? null
          : {BusinessFormValidation.sumMismatch: true};
    });
  }

  static double? _number(Object? value) {
    if (value == null || value.toString().trim().isEmpty) return null;
    return double.tryParse(value.toString().trim());
  }

  static String? applyServerMessage(
    FormGroup form,
    String message, {
    required Iterable<String> fieldOrder,
    Map<String, String> serverFieldAliases = const {},
  }) {
    final allowedFields = fieldOrder.toSet();
    final mapped = <String, String>{};
    final details = message
        .replaceFirst(
          RegExp(r'^(Validation error:\s*)', caseSensitive: false),
          '',
        )
        .split(';');

    for (final detail in details) {
      final separator = detail.indexOf(':');
      if (separator <= 0) continue;

      final path = detail.substring(0, separator).trim();
      final pathParts = path
          .split('.')
          .where((part) => part.isNotEmpty)
          .toList();
      final field = pathParts.isEmpty ? null : pathParts.last;
      final description = detail.substring(separator + 1).trim();
      final formField = serverFieldAliases[field] ?? field;
      if (formField != null &&
          allowedFields.contains(formField) &&
          description.isNotEmpty) {
        mapped[formField] = description;
      }
    }

    for (final entry in mapped.entries) {
      final control = form.control(entry.key);
      control.setErrors({
        ...control.errors,
        BusinessFormValidation.server: entry.value,
      }, markAsDirty: false);
      control.markAsTouched();
    }

    if (mapped.isEmpty || mapped.length != details.length) return message;
    return null;
  }

  static String? firstInvalidControl(
    FormGroup form,
    Iterable<String> fieldOrder,
  ) {
    form.markAllAsTouched();
    for (final field in fieldOrder) {
      if (form.control(field).invalid) return field;
    }
    return null;
  }

  static void clearServerError(AbstractControl<dynamic> control) {
    control.removeError(server);
  }
}
