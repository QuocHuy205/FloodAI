import 'json.dart';

enum ApiErrorKind {
  network,
  timeout,
  validation,
  unauthorized,
  forbidden,
  notFound,
  conflict,
  rateLimited,
  unavailable,
  server,
  invalidResponse,
}

class ApiException implements Exception {
  const ApiException(
    this.kind,
    this.message, {
    this.statusCode,
    this.fieldErrors = const {},
  });

  factory ApiException.http(int code, Object? payload) {
    final json = payload is Map ? object(payload) : <String, Object?>{};
    final errors = <String, List<String>>{};
    if (json['errors'] case final Map values) {
      for (final entry in values.entries) {
        if (entry.value case final List messages) {
          errors[entry.key.toString()] = messages.whereType<String>().toList();
        }
      }
    }
    final (kind, message) = switch (code) {
      400 || 422 => (
        ApiErrorKind.validation,
        'Dữ liệu chưa hợp lệ. Vui lòng kiểm tra lại.',
      ),
      401 => (
        ApiErrorKind.unauthorized,
        'Phiên hết hạn hoặc thông tin đăng nhập không đúng.',
      ),
      403 => (
        ApiErrorKind.forbidden,
        'Bạn không có quyền thực hiện thao tác này.',
      ),
      404 => (
        ApiErrorKind.notFound,
        'Không tìm thấy dữ liệu hoặc nội dung chưa được công khai.',
      ),
      409 => (
        ApiErrorKind.conflict,
        'Dữ liệu đã tồn tại hoặc trạng thái không cho phép thao tác.',
      ),
      429 => (
        ApiErrorKind.rateLimited,
        'Bạn thao tác quá nhanh. Vui lòng thử lại sau một phút.',
      ),
      503 => (
        ApiErrorKind.unavailable,
        'Dịch vụ tạm thời chưa sẵn sàng. Vui lòng thử lại sau.',
      ),
      _ => (ApiErrorKind.server, 'Máy chủ gặp lỗi (HTTP $code).'),
    };
    return ApiException(kind, message, statusCode: code, fieldErrors: errors);
  }

  final ApiErrorKind kind;
  final String message;
  final int? statusCode;
  // Contract validation retained for form field mapping; never log request/token.
  final Map<String, List<String>> fieldErrors;
  @override
  String toString() => message;
}
