> Lưu trữ: luồng/API trong tài liệu này đã được thay bằng GloFAS từ backend 168f87c. Xem [tích hợp hiện tại](glofas-mobile.md).

# Dự báo mực nước từ dữ liệu lịch sử

Đọc màn Dự báo mực nước trong [Stitch](https://stitch.google.com/projects/10365538413880413187) qua DOM/CSS và screenshot canvas trước khi triển khai. Tiếp tục route, client/config/session/MVVM và shell hiện có.

## Luồng

- Chi tiết trạm có nút Dự báo mực nước khi models API xác nhận hỗ trợ. Truyền station/basin và giờ điểm đang chọn nếu đúng đầu giờ. Nếu chưa có điểm, người dùng chọn ngày/giờ thủ công; không gán mốc2024 từ mẫu.
- Màn giữ nhãn Dự báo từ dữ liệu lịch sử và bottom bar Sông ngòi. Chọn ngày theo lịch nguồn, giờ0–23; không chuyển múi giờ thiết bị. Repository kiểm tra bằng UTC container để tránh giờ DST của điện thoại làm thay đổi đồng hồ nguồn.
- Chỉ POST khi bấm Xem dự báo. Một request đang chạy khóa request tiếp theo. Đổi giờ xóa kết quả và reference cũ ngay; phản hồi cũ bị bỏ. Giờ mới cần bấm chạy riêng sau khi lượt trước kết thúc. Chọn lại cùng giờ không xóa kết quả.
- Results lấy các horizon/target/value/nullable observed từ response và đối chiếu với model đang đăng ký. Không bịa mốc, đơn vị, số liệu hoặc số liệu đối chiếu0. Kiểm tra station/issue/version/horizon/target/hash/finite/so-ngưỡng trước hiển thị. Có mốc được chọn qua card hoặc chart.
- Card xếp dọc trên mobile để giữ giá trị gốc và ngày/giờ dễ đọc, tablet đủ rộng dùng ba cột. Khác mẫu minh họa ba cột ngắn trên390px có chủ đích. Source/limits mở rộng có phiên bản, runId, hash model/input, chất lượng, giờ nguồn, đơn vị và nguồn ngưỡng.
- NORMAL/THRESHOLD_EXCEEDED chỉ là so ngưỡng nghiên cứu trong contract hiện tại; không đổi thành mức báo động lũ. Q95/giá trị lấy từ response, không hardcode142 thành warning hoặc tạo confidence interval/độ sâu ngập.

## Biểu đồ và đối chiếu

ForecastChart dùng CustomPainter. Reference GET water_level trong48giờ, từ issue−47h tới issue+1giây (API to exclusive), chặn mọi điểm sau giờ gốc. Chọn đúng sourceName, bỏ SUSPECT/INVALID; paging/GET error riêng, không rerun POST khi retry reference.

Chart chỉ vẽ12giờ cuối của chuỗi mực nước tham chiếu, không gọi đó là toàn bộ ba chuỗi đầu vào. Backend tự đọc48giờ của Trung Trang water/discharge và Hòn Dấu water trước khi tính. App không gửi bất kỳ quan trắc hoặc future targets trong body POST.

Dự báo hiển thị sau đường phân cách giờ gốc, nét đứt tại các mốc trả về. Đối chiếu số liệu lịch sử là toggle riêng, dùng observedWaterLevelRaw nullable trong response, vẽ marker khác. Không gọi là “thực đo đã xác minh” khi đơn vị/giờ/nguồn còn chưa được xác minh. Toggle không gọi mạng hoặc tạo lượt dự báo mới.

## API, lỗi và số lượt

- GET /api/v1/stations/{id}/models: hỗ trợ theo đúng trạm.
- POST /api/v1/forecasts/historical: body chỉ stationId,issueTimeLocal không offset, đúng đầu giờ. Mỗi thành công gọi inference và lưu một lượt mới theo service backend; app không auto-run/auto-retry. Chạy lại sau thành công ghi rõ “lượt mới”; lỗi chưa rõ kết quả giải thích khả năng đã tạo lượt.
- GET /api/v1/stations/{id}/observations: chỉ reference, không làm thay công việc chuẩn bị input của backend.
-400/422: chọn giờ/đầu vào hoặc điều kiện dự báo chưa đáp ứng.404: trạm không còn khả dụng.429: chờ giới hạn.503: dịch vụ chưa sẵn sàng. Timeout/network/response sai không tạo kết quả mẫu. Reference lỗi không che kết quả dự báo đã xác nhận.

Backend hiện chỉ hỗ trợ bộ Văn Úc2021–2022,48giờ ba chuỗi và các horizon1/3/6. API chưa có danh sách giờ đủ đầu vào/coverage nên UI không giả định mọi giờ là hợp lệ. UnitStatus hiện UNVERIFIED và timeBasis SOURCE_LOCAL_UNVERIFIED; không gán m/cm. Phát lại lịch sử chưa triển khai nên chưa có nút mở route rỗng theo mẫu.

## Kiểm thử và môi trường

```powershell
dart format --output=none --set-exit-if-changed lib test integration_test test_driver
flutter analyze
flutter test
flutter test test/live_backend_test.dart --dart-define=RUN_LIVE_API=true --dart-define=RUN_LIVE_DATA=true
flutter test test/live_forecast_test.dart --dart-define=RUN_LIVE_FORECAST=true
# Chỉ bật khi worker/bundle đúng phiên bản sẵn sàng: tạo một forecast run thật.
flutter test test/live_forecast_test.dart --dart-define=RUN_LIVE_FORECAST=true --dart-define=RUN_LIVE_FORECAST_SUCCESS=true
$env:ANDROID_HOME="C:\Users\ADMIN\AppData\Local\Android\Sdk"
$env:FLOODAI_TEST_DEVICE="emulator-5556"
flutter drive --driver=test_driver/weather_main.dart --target=integration_test/historical_forecast_test.dart -d emulator-5556 --dart-define=API_BASE_URL=http://10.0.2.2:5289
flutter build apk --debug --dart-define=API_BASE_URL=http://10.0.2.2:5289
```

24 unit/widget test mới bao phủ explicit/serialized POST, query/race/dispose, body không future data, nullable comparison, reference retry/quality/upper bound, invalid scope/horizons/targets/hash/status, models empty/error,422/503/429/404, widget controls/source và chữ2x320×640/390×844/768×1024.

Tại lúc triển khai, backend thật trả422 cho2099 và503 cho giờ hợp lệ2022-10-15T12:00:00; worker8091 không chạy. Chưa tìm thấy đúng bộ ml/runs/van_uc_trung_trang/backtest-2022-h2 gồm manifest,baubj và forecast_data.py; Python hiện thiếu xgboost. Không thay bằng model LarNO/Đà Nẵng, không đăng ký lại hash hoặc train model mới. Đã hỏi người dùng đường dẫn thư mục ml. Chưa xác nhận200 dự báo thật; success case có opt-in riêng, không coi503 là test200 thành công.

Kết quả UI populated dùng fixture chỉ trong test, không fallback trong app. Android dùng input adapter; không gõ bàn phím native thủ công. Kết quả lệnh/ảnh/APK cuối ghi tại PROGRESS.md. Không tạo tài khoản, ghi cộng đồng hoặc sửa backend. iOS chưa build trên Windows.
