> Cập nhật 29/11/2026: Sông ngòi dùng module `flow` MVVM với GloFAS Direct. Phần mô tả Văn Úc/quan trắc/dự báo lịch sử bên dưới là lịch sử triển khai, không còn là luồng đang hoạt động. Xem [contract hiện tại](docs/glofas-mobile.md).

# FloodAI Flutter

Ứng dụng Android/iOS, package Dart `flood_ai`, tên hiển thị **FloodAI**.
Tạo tại `D:\HOC_TAP\nam_4\DACN2\FloodAFrontend`, dùng Flutter 3.32.5 / Dart 3.8.1 hiện có.

## Phạm vi hiện tại

Đã tiếp tục dự án có sẵn theo MVVM, không khởi tạo lại hoặc thay backend/client/session.

- **Main Thời tiết theo Stitch:** header/selector trong suốt; ảnh liên tục đến hết hourly; nhiệt độ, điều kiện,4 thông số; hourly kéo ngang; daily7 ngày/source nền sáng. Font Be Vietnam Pro và Material Symbols Outlined được đóng gói local đúng design system.
- **Shell:** một bottom bar5 mục, gạch active màu xanh, safe area; Navigator riêng mỗi tab, giữ thanh điều hướng khi mở picker/chi tiết/xác thực. Các tab ngoài phạm vi vẫn giữ mức triển khai trước đó.
- **Chọn khu vực:** tìm bằng API có debounce, clear, đang xem, loading/error/empty/retry; chọn trả về Main, không tự follow. Chống response cũ và sai areaId, không hiện dữ liệu địa phương cũ dưới tên mới.
- **Dữ liệu thật:** GET areas/current/forecast; số nullable không thay bằng0; lỗi một API không xóa phần còn dùng được; refresh cùng khu vực giữ dữ liệu lần trước với timestamp/thông báo khi lỗi. Không có mock trong runtime.
- **Nguồn và thời gian:** tên/URL từ API, định dạng theo timezone nguồn; phân biệt validAt/fetchedAt và khoảng đo mưa. Không dùng sample Đà Nẵng hoặc số liệu Stitch làm dữ liệu app.
- Các repository/session/auth và View cơ bản cộng đồng/hydrology/profile đã có được giữ lại. Session vẫn dùng secure storage, không thêm refresh flow.

Xem [đối chiếu thiết kế](docs/stitch-weather.md), [nguồn ảnh](assets/weather/SOURCES.md), [tiến độ và kết quả kiểm tra](PROGRESS.md).

**Ngoài phạm vi đợt này:** hoàn thiện UI cộng đồng/composer/media/theo dõi, biểu đồ/replay, form tài khoản còn lại và quản trị mobile. Không coi các màn Stitch khác là chức năng đã triển khai. Admin catalog/models/thresholds vẫn chưa có repository.

## Kiến trúc

Xem [docs/architecture.md](docs/architecture.md).

```text
lib/
  main.dart                     # bootstrap
  app/                          # composition root, MaterialApp, shell/navigation
  core/
    config/                     # API_BASE_URL
    network/                    # HTTP, JSON, lỗi, phân trang
    session/                    # kho token và vòng đời phiên
    state/                      # base ViewModel
    theme/                      # design tokens
  features/
    auth/                       # models / repositories / view_models / views
    areas/
    weather/
    community/
    hydrology/
    forecasts/
    profile/
    administration/
    connection/
  shared/widgets/               # trạng thái tải/lỗi dùng chung
test/                           # unit, widget và HTTP thật có opt-in
```

Mỗi feature chỉ tạo các lớp đã có trách nhiệm thực tế; chưa tạo View/ViewModel trống cho luồng sẽ làm sau.

## Chạy

```powershell
cd D:\HOC_TAP\nam_4\DACN2\FloodAFrontend
flutter pub get
flutter emulators --launch Pixel_9
flutter run -d emulator-5554 --dart-define=API_BASE_URL=http://10.0.2.2:5289
```

Backend local:

```powershell
cd D:\HOC_TAP\nam_4\DACN2\FloodAIBackend
dotnet run --project FloodAI.Api --launch-profile http
```

Cấu hình PostgreSQL bằng **Manage User Secrets** của `FloodAI.Api`, khóa `ConnectionStrings:FloodAI`, theo README backend. Không đặt chuỗi kết nối PostgreSQL, mật khẩu database hoặc SMTP trong Flutter. `/health` trả 200 vẫn có thể đồng thời có lỗi database ở `/api/v1/areas`.

| Môi trường | API_BASE_URL |
| --- | --- |
| Android emulator mặc định | `http://10.0.2.2:5289` |
| iOS simulator trên Mac | `http://localhost:5289` |
| Điện thoại thật | URL HTTPS của backend hoặc IP LAN của máy backend cho phát triển |
| Release | Bắt buộc truyền origin HTTPS, ví dụ `https://api.example.com` |

Truyền **origin**, không gồm `/api/v1`; client tự thêm prefix. Không dùng `localhost` của điện thoại để chỉ máy phát triển. Với máy thật, backend phải lắng nghe trên interface LAN thích hợp và firewall cho phép cổng đó. Android chỉ bật cleartext trong manifest **debug**. iOS cho phép local networking, không bật `NSAllowsArbitraryLoads`; dùng HTTPS đáng tin cậy nếu cấu hình iOS/LAN không cho HTTP. Release kiểm tra HTTPS ngay khi bootstrap.

Ưu tiên Android/iOS; backend hiện chưa có CORS nên không dùng `flutter run -d chrome` làm kiểm thử mobile. Không coi Flutter Web là website Admin desktop. Trên Windows không build được iOS; cần macOS/Xcode để xác minh.

## Kiểm tra

```powershell
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
flutter build apk --debug --dart-define=API_BASE_URL=http://10.0.2.2:5289
```

Các test mặc định dùng transport giả trong **test**, không đưa mock vào app. Test HTTP thật chỉ đọc dữ liệu, bật riêng sau khi chạy backend:

```powershell
flutter test test/live_backend_test.dart --dart-define=RUN_LIVE_API=true
# Sau khi cấu hình User Secrets/database:
flutter test test/live_backend_test.dart --dart-define=RUN_LIVE_API=true --dart-define=RUN_LIVE_DATA=true
```

`RUN_LIVE_DATA` cần khu vực có tọa độ và backend truy cập Open-Meteo. Không tự đăng ký tài khoản hoặc ghi dữ liệu trong test HTTP thật.

Tài liệu chính thức đã tham khảo: [Flutter networking](https://docs.flutter.dev/cookbook/networking/fetch-data), [flutter_secure_storage](https://pub.dev/packages/flutter_secure_storage).

Xem [PROGRESS.md](PROGRESS.md) cho kết quả kiểm tra thực tế và phần đang chờ.

## Kiểm tra trên Android emulator

Chạy UI Main với backend thật và lưu ảnh kiểm chứng:

```powershell
# Dùng ID từ flutter devices; emulator kiểm thử riêng hiện có tên FloodAI_UI.
$env:FLOODAI_TEST_DEVICE="emulator-5556"
$env:ANDROID_HOME="C:\Users\ADMIN\AppData\Local\Android\Sdk"
flutter drive --driver=test_driver/weather_main.dart --target=integration_test/weather_main_test.dart -d emulator-5556 --dart-define=API_BASE_URL=http://10.0.2.2:5289
```

Ảnh picker/Main/daily/source được lưu tại `build/ui-check/`. Integration test chỉ đọc dữ liệu, không đăng nhập hay follow khu vực. Driver xuất ảnh trước khi Flutter dọn app kiểm thử và xác minh PNG hoàn chỉnh khi ADB tạm mất kết nối.

Pixel_9 cũ thiếu dung lượng; đã tạo FloodAI_UI riêng từ system imageAndroid36 có sẵn, data8GiB. Không xóa dữ liệu Pixel_9. Để mở app bình thường: `flutter run -d emulator-5556 --dart-define=API_BASE_URL=http://10.0.2.2:5289`.

Bản release cần signing riêng trước khi phân phối; signing mặc định của template dành cho phát triển. Chưa build iOS trên Windows.


## Khu vực theo dõi
Tab Khu vực dùng danh sách theo tài khoản, thêm qua picker, menu bỏ theo dõi và hoàn tác. Khách có thể mở danh mục công khai hoặc đăng nhập qua tab Cá nhân. Theo dõi không bật thông báo đẩy.

Chi tiết mapping API, giới hạn màn tổng quan và cách chạy kiểm thử Android: [docs/stitch-followed-areas.md](docs/stitch-followed-areas.md). Các ảnh authenticated có hậu tố fixture là dữ liệu kiểm thử, không phải kết quả ghi Supabase thật.


## Tổng quan khu vực
Mở một khu vực từ danh sách theo dõi hoặc danh mục công khai để xem thời tiết, bài cộng đồng và nút theo dõi. Các phần tải/lỗi độc lập; dự báo chuyển Main đúng khu vực, xem tất cả mở Community đã lọc. Tap preview mở route đọc bài công khai.

Mapping/giới hạn và lệnh chạy Android: [docs/stitch-area-overview.md](docs/stitch-area-overview.md). Route chi tiết hiện có bình luận và báo cáo; xem docs/stitch-post-details.md.


## Cộng đồng
Bảng tin có chọn khu vực, lọc đúng loại API, phân trang, refresh/error/retry, mở bài công khai và báo cáo. Nút Đăng bài mở form gửi duyệt có ảnh tùy chọn; guest cần đăng nhập. Bài của tôi cho xem trạng thái và ảnh đã gửi, không đưa bài pending vào feed công khai.

Thiết kế, API, xử lý gửi chưa rõ kết quả, ảnh và giới hạn kiểm thử: [docs/stitch-community.md](docs/stitch-community.md). Chi tiết bài viết và bình luận đã được triển khai ở bước tiếp theo; sửa/xóa vẫn ngoài phạm vi.


## Chi tiết bài viết và bình luận
Nội dung đầy đủ, tên khu vực, ảnh thu phóng, comments công khai phân trang, form gửi và Bình luận của tôi, báo cáo bài/bình luận. Backend hiện trả APPROVED ngay khi tạo bình luận; app hiển thị theo trạng thái thật, không luôn báo chờ duyệt. Giữ shell năm tab và bảo vệ bản nháp/phiên/gửi trùng.

API, khác biệt Stitch và lệnh kiểm tra: [docs/stitch-post-details.md](docs/stitch-post-details.md). Không thay đổi backend.


## Sông ngòi
Danh sách trạm công khai có tìm kiếm không dấu theo tên/mã/hệ thống, lọc lưu vực, nhóm trạm, trạng thái hỗ trợ dự báo riêng và retry từng phần. Tap mở Thông tin trạm cơ bản với metric/unit và hỗ trợ lịch sử từ API; Back giữ tìm kiếm, bottom bar vẫn ở Sông ngòi.

API và giới hạn của bước danh sách (bộ lọc nhánh chưa có contract; Chi tiết trạm được làm ở bước tiếp bên dưới): [docs/stitch-rivers.md](docs/stitch-rivers.md). Không tự lưu trạm khi xem và không gán số đo/đơn vị từ mẫu Stitch.


## Chi tiết trạm và lịch sử
Route trạm hiện có chọn thông số, ngày kết thúc và khoảng7/14/30ngày, biểu đồ Flutter với điểm chọn/nguồn/chất lượng/khoảng trống, phân trang và retry. Lưu/bỏ lưu có kiểm tra phiên và xác nhận; khách vẫn xem lịch sử được.

Giờ/đơn vị hiện chưa được nguồn xác minh nên UI giữ valueRaw và ghi rõ giới hạn. API chưa có min/max ngày dữ liệu: chọn ngày phù hợp bằng date picker; cửa sổ08–14/10/2021 đã thử với dữ liệu hiện có. Không tự gán ngày mẫu hoặc số liệu hiện tại. Dự báo đã được triển khai ở bước dưới; phát lại còn bước riêng. API và lệnh kiểm tra: [docs/stitch-station-history.md](docs/stitch-station-history.md).


## Dự báo mực nước từ lịch sử
Chi tiết trạm có hỗ trợ dự báo mở màn chọn ngày/giờ nguồn, chạy theo yêu cầu, kết quả từng horizon/target, biểu đồ tham chiếu trước giờ gốc và dự báo sau giờ gốc, đối chiếu quan trắc riêng và nguồn/ngưỡng nghiên cứu. Không gán m/cm hoặc dùng số minh họa khi API lỗi.

API POST forecasts/historical tạo một lượt mới khi thành công, không tự chạy/retry; đổi giờ xóa kết quả cũ. Worker8091 hiện chưa chạy và thiếu bộ model Văn Úc phù hợp: backend đã kiểm tra422/503, chưa có200 thực. Kết quả thành công trong ảnh có hậu tố fixture chỉ là kiểm thử. Cần thư mục ml với manifest/3ubj/forecast_data.py đúng backtest-2022-h2; không thay bằng model Đà Nẵng. Chi tiết: [docs/stitch-historical-forecast.md](docs/stitch-historical-forecast.md).

### Nền thời tiết ảnh/video
Main dùng video local mute/loop theo mã WMO và ngày/đêm, có ảnh dự phòng và chế độ giảm chuyển động. Đọc [mapping, lifecycle và giới hạn](docs/weather-background.md), [nguồn và giấy phép](assets/weather/SOURCES.md). Clear-night và trạng thái trung tính dùng ảnh tĩnh; không phải camera tại địa phương. Cần chạy lại app sau khi cập nhật package/asset, hot reload không cài plugin native mới.
