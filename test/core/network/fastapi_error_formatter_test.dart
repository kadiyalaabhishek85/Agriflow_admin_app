import 'package:agriflow_admin/core/network/fastapi_error_formatter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('FastApiErrorFormatter', () {
    test('preserves nested field paths from FastAPI validation details', () {
      expect(
        FastApiErrorFormatter.format([
          {
            'loc': ['body', 'items', 0, 'quantity_kg'],
            'msg': 'Input should be greater than 0',
          },
          {
            'loc': ['body', 'warehouse_id'],
            'msg': 'Field required',
          },
        ]),
        'items.0.quantity_kg: Input should be greater than 0; '
        'warehouse_id: Field required',
      );
    });

    test('keeps form-level conflict messages readable', () {
      const message = 'Warehouse capacity changed; refresh and try again.';
      expect(FastApiErrorFormatter.format(message), message);
    });
  });
}
