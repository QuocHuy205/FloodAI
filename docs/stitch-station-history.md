> Lưu trữ: luồng/API trong tài liệu này đã được thay bằng GloFAS từ backend 168f87c. Xem [tích hợp hiện tại](glofas-mobile.md).

# Chi tiết trạm và biểu đồ lịch sử

Đọc màn **Chi tiết trạm** của [Stitch](https://stitch.google.com/projects/10365538413880413187) qua DOM/CSS và ảnh canvas trước khi sửa. Nâng route StationInfoView hiện có; giữ MVVM, client, cấu hình, session và Navigator của tab Sông ngòi.

## Giao diện và dữ liệu

- Header quay lại/tên trạm/lưu trạm; metadata theo catalog và nhãn Dữ liệu lịch sử, không phải số liệu hiện tại.
- Chọn metric có thật; ưu tiên water_level nếu API đăng ký, nếu không dùng metric đầu tiên. Không đổi tên thông số khác thành Mực nước.
- Khoảng 7/14/30 ngày tính theo ngày kết thúc bao gồm cả ngày cuối. Request dùng from bao gồm, to không bao gồm, ISO source-local không có offset. Không chuyển giờ nguồn qua múi giờ thiết bị. Ngày đầu chọn theo lịch thiết bị chỉ là gợi ý nhập, không phải khẳng định có quan trắc ngày đó.
- Thẻ điểm chọn giữ valueRaw, nhãn chất lượng và giờ nguồn. Chạm biểu đồ chọn điểm gần nhất; Điểm trước/Điểm sau cho phép truy cập mà không cần thao tác chính xác trên đường vẽ. Không lấy điểm chọn để gọi là giá trị hiện tại.
- Biểu đồ Flutter CustomPainter, không dùng ảnh chart hoặc WebView, không thêm thư viện. Trục thời gian theo toàn khoảng chọn; nhãn trục tung rút gọn để đọc được, thẻ điểm chọn giữ giá trị gốc riêng. VALID là hợp lệ theo nguồn, chưa đủ chứng minh thực đo; SOURCE_UNVERIFIED nét đứt, SUSPECT điểm nghi vấn, INVALID dấu chéo. Trạng thái khác ghi nguyên mã chất lượng, không tự coi là ước tính/thực đo.
- Chỉ nối hai điểm cùng nguồn/trạng thái hỗ trợ nối, cách đúng một giờ. Khoảng khác để trống; tô khoảng không có điểm giữa các timestamp cách hơn một giờ. Đây là quy tắc hiển thị được ghi trên UI, không phải cadence do API cung cấp. Không nội suy, không thay thiếu bằng 0. Không nối qua chất lượng nghi vấn/không hợp lệ hoặc đổi nguồn.
- Phân trang theo hasNextPage, hiển thị số đã tải và cảnh báo khi chưa tải hết. Phần chưa tải không coi là dữ liệu thiếu. Lỗi trang sau giữ trang đã tải, retry đúng trang; đổi metric/ngày/khoảng xóa điểm cũ ngay và vô hiệu hóa response cũ. Response phải khớp metric/from/to/page/timeBasis, hữu hạn, đúng thứ tự và trong khoảng.
- Nguồn mở rộng có tên/URL thực, timeBasis, quality và availableAt nếu có. availableAt là thời điểm khả dụng theo response, không đổi thành giờ quan trắc/giờ nhập tệp.

## Lưu trạm

Khách mở lời mời đăng nhập, vẫn đọc lịch sử được. Người đăng nhập đọc trạng thái lưu trước khi đổi; chưa rõ trạng thái thì chỉ cho kiểm tra lại. PUT/DELETE tuần tự, bỏ lưu có xác nhận nêu tên trạm. Kết quả mạng chưa rõ không báo thành công hoặc lặp lệnh; đọc lại trạng thái trước khi thao tác tiếp. Owner/generation/dispose guard ngăn phản hồi hay xác nhận cũ tác động đến phiên mới. Chọn/xem trạm không tự lưu, không đăng ký thông báo đẩy. Màn danh sách Trạm đã lưu và luồng tự quay lại sau đăng nhập chưa mở rộng trong bước này.

## API

| API | Dùng cho |
| --- | --- |
| GET stations/{id}/metrics | Metric và đơn vị danh mục |
| GET stations/{id}/models | Hỗ trợ dự báo đã đăng ký |
| GET stations/{id}/observations?metric=&from=&to=&page=&pageSize=1000 | Quan trắc gốc, chất lượng, nguồn và phân trang |
| GET me/followed-stations | Trạng thái lưu theo phiên |
| PUT me/followed-stations/{id} | Lưu trạm, idempotent |
| DELETE me/followed-stations/{id} | Bỏ lưu trạm |

Tất cả có tiền tố /api/v1. GET công khai không mang token; các endpoint me yêu cầu phiên. Không sửa source backend, chạy migration hoặc gọi dự báo để lấp dữ liệu thiếu.

## Khác thiết kế và giới hạn contract

API hiện trả unit=null và SOURCE_LOCAL_UNVERIFIED/SOURCE_UNVERIFIED. UI ghi đơn vị chưa cung cấp, giá trị gốc và giờ nguồn chưa xác minh; không lấy đơn vị m hoặc số2,85 từ Stitch. Backend không có quality enum ESTIMATED/MEASURED: không dựng hai trạng thái này từ mẫu.

API chưa cung cấp coverage min/max timestamp, cadence hoặc xác minh đơn vị. Người dùng chọn ngày lịch sử bằng date picker (hỗ trợ lịch1900–2100, không có nghĩa toàn khoảng có dữ liệu); không hạn chế thành ngày “đã có dữ liệu” khi chưa được API xác nhận. Ngày mặc định hiện có thể rỗng nếu nguồn chỉ chứa quá khứ. Có thể thử cửa sổ08–14/10/2021 đã đối chiếu bằng API trên database hiện tại; mốc này chỉ ở tài liệu/test, không hardcode thành mặc định sản phẩm.

Thông tin nhánh sông chưa có trong catalog, không bịa theo tên trạm. Có model/horizon hỗ trợ không chứng minh có đầu vào hoặc bản dự báo tại mọi thời điểm. Dự báo AI và phát lại lịch sử vẫn là bước riêng, không hiển thị nút dẫn đến chức năng trống.

## Kiểm chứng

```powershell
dart format --output=none --set-exit-if-changed lib test integration_test test_driver
flutter analyze
flutter test
flutter test test/live_backend_test.dart --dart-define=RUN_LIVE_API=true --dart-define=RUN_LIVE_DATA=true
$env:ANDROID_HOME="C:\Users\ADMIN\AppData\Local\Android\Sdk"
$env:FLOODAI_TEST_DEVICE="emulator-5556"
flutter drive --driver=test_driver/weather_main.dart --target=integration_test/station_history_test.dart -d emulator-5556 --dart-define=API_BASE_URL=http://10.0.2.2:5289
flutter build apk --debug --dart-define=API_BASE_URL=http://10.0.2.2:5289
```

Unit/widget bao phủ source clock, giá trị nhỏ không làm tròn thành0, contract/quality/gap, race/clear/404/paging/retry, owner/unknown save/double submit, chọn ngày/điểm/nguồn, guest và chữ2x tại320×640/390×844/768×1024. Android dùng quan trắc thật cho lịch sử/provenance và fixture cho chất lượng/gap/lỗi/save; text input qua Flutter adapter. Không tạo tài khoản hoặc thực hiện ghi Supabase bằng công cụ kiểm thử. Kết quả/ảnh/APK cuối cùng ghi tại PROGRESS.md; iOS chưa build trên Windows.
