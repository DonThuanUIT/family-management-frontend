import 'package:dio/dio.dart';
import 'package:familyfund_app/core/widgets/error_message_box.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('shows the backend business rule message on HTTP 400', () {
    final request = RequestOptions(path: 'events/EVT_TEST/close');
    const message = 'Sự kiện phải ở trạng thái Đã bế mạc trước khi khóa sổ.';
    final error = DioException.badResponse(
      statusCode: 400,
      requestOptions: request,
      response: Response(
        requestOptions: request,
        statusCode: 400,
        data: {'success': false, 'message': message},
      ),
    );

    expect(formatErrorMessage(error), message);
  });
}
