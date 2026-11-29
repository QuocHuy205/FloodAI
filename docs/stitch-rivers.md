> Lưu trữ: luồng/API trong tài liệu này đã được thay bằng GloFAS từ backend 168f87c. Xem [tích hợp hiện tại](glofas-mobile.md).

# Sông ngòi — danh sách trạm

Đọc màn Sông ngòi trong [Stitch](https://stitch.google.com/projects/10365538413880413187), gồm DOM/CSS và ảnh canvas trước khi triển khai. Tiếp tục project hiện có, giữ MVVM/client/session/config/theme/shell.

## Phạm vi

- Header Sông ngòi, tìm tên/mã trạm hoặc tên hệ thống sông, nút xóa, bộ lọc hệ thống cuộn ngang, danh sách nhóm theo lưu vực.
- Danh mục lấy từ API; tìm kiếm cục bộ không dấu trên danh mục đã tải. Backend chưa có API tìm trạm hoặc phân trang danh mục. Không tạo endpoint tìm kiếm giả.
- Caption hỗ trợ dự báo lấy riêng từ models của từng stationId. Đang kiểm tra/lỗi/chưa có hỗ trợ là các trạng thái khác nhau; lỗi không chuyển thành danh sách model rỗng. Không đoán theo tên/mã trạm hoặc mượn model của trạm khác.
- Catalog/lưu vực/model có loading/empty/error/retry; lỗi nhóm giữ các nhóm còn lại. Query và filter giữ khi Back/đổi tab/refresh cùng danh mục; lựa chọn được xóa khi lưu vực không còn trong response. Không hiện “không tìm thấy” khi nhóm đang thiếu vì lỗi/tải.
- Tap mở route Thông tin trạm cơ bản: mã, lưu vực, tọa độ nếu đủ, metric/unit và hỗ trợ dự báo thật. Metrics và models tải/lỗi/retry riêng. Bottom bar vẫn ở tab Sông ngòi, Back giữ danh sách/tìm kiếm.

## Khác thiết kế và phần chưa triển khai

Contract StationSummary chỉ có id/code/name/type/latitude/longitude, không có branch hoặc quan hệ station–branch. Backend chưa có API danh mục nhánh sông: không hiển thị bộ lọc Nhánh sông hoặc bịa subtitle nhánh theo mẫu. Không thêm dữ liệu Vu Gia–Thu Bồn nếu backend chỉ có Văn Úc.

Đây là bước màn danh sách và route thông tin cơ bản. **Chưa hoàn thành full Chi tiết trạm với biểu đồ/điểm chọn lịch sử, lưu trạm, màn dự báo AI hoặc phát lại lịch sử.** Không dựng biểu đồ mẫu hoặc nút dẫn đến chức năng trống. Các phần này cần bước riêng với from/to, source-local clock, chất lượng, khoảng thiếu và nguồn dữ liệu thật.

Không lấy một số gần nhất để gọi là hiện tại; không hiển thị số đo hoặc đơn vị phỏng đoán. Unit null ghi rõ chưa được cung cấp. Có model hỗ trợ không chứng minh có đầu vào đầy đủ hoặc dự báo ở mọi thời điểm. Không tạo cảnh báo lũ hoặc score rủi ro.

## API

| GET | Dùng cho |
| --- | --- |
| /api/v1/basins | Danh mục hệ thống/lưu vực |
| /api/v1/basins/{id}/stations | Trạm theo đúng nhóm |
| /api/v1/stations/{id}/models | Hỗ trợ dự báo riêng từng trạm |
| /api/v1/stations/{id}/metrics | Thông số và đơn vị trong danh mục |

Tất cả công khai, không gửi token. Chọn/tìm/xem trạm không tự theo dõi hoặc gọi PUT/DELETE. Không thay đổi source backend hoặc cấu hình bí mật.

## Kiến trúc và kiểm tra

HydrologyViewModel quản lý catalog/query/filter, group/model states và revision; giới hạn fan-out ba nhóm cùng lúc, bốn model request mỗi nhóm. Refresh/dispose vô hiệu hóa response cũ, retry có version riêng. RiverHeader/RiverStationTile tái sử dụng token theme; StationInfoViewModel quản lý thông số và model độc lập. AppShell khởi tải khi lần đầu chọn tab Sông ngòi, giữ Navigator lồng và trạng thái khi đổi tab.

```powershell
dart format --output=none --set-exit-if-changed lib test integration_test test_driver
flutter analyze
flutter test
flutter test test/live_backend_test.dart --dart-define=RUN_LIVE_API=true --dart-define=RUN_LIVE_DATA=true
$env:ANDROID_HOME="C:\Users\ADMIN\AppData\Local\Android\Sdk"
$env:FLOODAI_TEST_DEVICE="emulator-5556"
flutter drive --driver=test_driver/weather_main.dart --target=integration_test/rivers_test.dart -d emulator-5556 --dart-define=API_BASE_URL=http://10.0.2.2:5289
flutter build apk --debug --dart-define=API_BASE_URL=http://10.0.2.2:5289
```

15 test mới bao gồm readonly/public/no-auto-follow, search/filter, group errors/retry, stale catalog/model/dispose, refresh thất bại khi nhóm chưa tải xong, refresh/selection, metrics/model failure độc lập,404, Back/tab và layout2x320×640/390×844/768×1024; kiểm tra thêm ô tìm/xóa khi keyboard inset220.

Android integration dùng backend thật cho catalog/info, fixture chỉ trong test cho multi-basin/search/error/retry. Text nhập bằng Flutter test adapter, không tuyên bố gõ bàn phím native thủ công. Ảnh có hậu tố live/fixture rõ ràng tại build/ui-check. Kết quả thực tế cuối cùng, ảnh đã xem, APK và giới hạn ghi tại PROGRESS.md. Chưa build iOS trên Windows.
