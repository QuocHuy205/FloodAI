# Flutter với backend 168f87c

Luồng Sông ngòi dùng danh mục river-basins, forecast-locations và areas/{areaCode}/hydrology.
Chọn điểm để GET flow-forecasts/{stationCode}. Không dùng API historical/metrics/observations/models đã bị xóa.
Lưu vực và điểm theo dõi dùng me/follows với BASIN hoặc FORECAST_LOCATION, định danh bằng code.
Các khu vực theo dõi hiện có vẫn dùng followed-areas, không chuyển ID khu vực sang ID trạm.

Màn chi tiết hiển thị lưu lượng m³/s theo ngày UTC, summary, chất lượng/stale, nguồn và thời gian lấy.
Không đổi lưu lượng thành mực nước hoặc cấp báo động. Điểm chưa active không gọi dự báo.
Chọn địa phương chỉ lọc tham chiếu địa lý; không tự follow, không kết luận tỉnh bị ngập.
Phiên thay đổi vô hiệu hóa request theo dõi đang chạy; đổi khu vực vô hiệu hóa response cũ.
Weather đọc isStale và báo dữ liệu cũ; dữ liệu thiếu không thay bằng 0.

Code/test của luồng Văn Úc cũ được sao lưu trong TEMP trước khi thay thế; test cũ không còn đại diện contract backend mới.

## Kiểm tra thực tế
- flutter analyze sạch; full suite 129 passed, 6 live opt-in skipped; module 10 passed sau chốt UTC chart.
- flutter test test/live_flow_test.dart --dart-define=RUN_LIVE_FLOW=true --dart-define=API_BASE_URL=http://127.0.0.1:5291: passed với backend168f87c và dữ liệu Open-Meteo thật.
- Widget test có chữ1.6x, bottom bar ở chi tiết, cuộn đến nguồn, unsupported,503,retry; ảnh trong build/ui-check/glofas-*.png là fixture, chưa xác minh render native. Một số font control widget test khác native.
- Release APK dùng https://api.lengoquocbo.me build thành công. Chưa cài A22 theo lựa chọn của user; follow ghi/đăng nhập thật và UI moderator chưa được kiểm tra/tích hợp tương ứng.
