import 'package:flutter_test/flutter_test.dart';
import 'package:reactive_forms/reactive_forms.dart';
import 'package:agriflow_admin/core/forms/business_form_validation.dart';

void main() {
  group('BusinessFormValidation', () {
    test('validates trimmed text and contract length limits', () {
      final form = FormGroup({
        'name': FormControl<String>(
          value: '   ',
          validators: [
            BusinessFormValidation.trimmedText(
              isRequired: true,
              minLength: 2,
              maxLength: 8,
            ),
          ],
        ),
      });

      expect(form.control('name').errors, {
        BusinessFormValidation.requiredTrimmed: true,
      });
      form.control('name').value = '  Warehouse  ';
      expect(form.control('name').errors, {
        BusinessFormValidation.maxLengthTrimmed: 8,
      });
      form.control('name').value = '  Grain  ';
      expect(form.control('name').valid, isTrue);
    });

    test('rejects invalid numbers and excess decimal precision', () {
      final control = FormControl<String>(
        value: '1.234',
        validators: [
          BusinessFormValidation.decimal(
            decimalPlaces: 2,
            isRequired: true,
            minimum: 0,
          ),
        ],
      );

      expect(control.invalid, isTrue);
      control.value = '-1';
      expect(control.errors[BusinessFormValidation.minValue], 0);
      control.value = '2.50';
      expect(control.valid, isTrue);
    });

    test('revalidates cross-field totals as values change', () {
      final form = FormGroup({
        'raw': FormControl<String>(value: '10.00'),
        'good': FormControl<String>(value: '8.00'),
        'wastage': FormControl<String>(
          value: '1.00',
          validators: [
            BusinessFormValidation.decimal(
              decimalPlaces: 2,
              isRequired: true,
              minimum: 0,
            ),
            BusinessFormValidation.sumEquals(
              firstControl: 'good',
              secondControl: 'wastage',
              totalControl: 'raw',
            ),
          ],
        ),
      });
      form.control('wastage').updateValueAndValidity();

      expect(
        form.control('wastage').errors[BusinessFormValidation.sumMismatch],
        isTrue,
      );
      form.control('wastage').value = '2.00';
      expect(form.control('wastage').valid, isTrue);
    });

    test('maps nested FastAPI field errors onto their matching controls', () {
      final form = FormGroup({
        'quantity_kg': FormControl<String>(),
        'good_quantity_kg': FormControl<String>(),
      });

      final formError = BusinessFormValidation.applyServerMessage(
        form,
        'Validation error: body.good_quantity_kg: must be non-negative; '
        'body.quantity_kg: must be positive',
        fieldOrder: const ['quantity_kg', 'good_quantity_kg'],
      );

      expect(formError, isNull);
      expect(
        form.control('good_quantity_kg').errors[BusinessFormValidation.server],
        'must be non-negative',
      );
      expect(
        form.control('quantity_kg').errors[BusinessFormValidation.server],
        'must be positive',
      );
    });

    test('keeps unmapped validation and conflict messages at form level', () {
      final form = FormGroup({'amount': FormControl<String>()});
      const message = 'Warehouse capacity changed; refresh and try again.';

      expect(
        BusinessFormValidation.applyServerMessage(
          form,
          message,
          fieldOrder: const ['amount'],
        ),
        message,
      );
    });
  });
}
