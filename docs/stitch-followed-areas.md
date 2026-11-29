# Khu vực theo dõi

Tham chiếu: https://stitch.google.com/projects/10365538413880413187 , màn “Khu vực theo dõi” và picker “Chọn khu vực”. Đã đọc DOM/style và ảnh canvas trước khi triển khai.

- Header 24/32, đậm700; mô tả16/24; gutter16, khoảng cách8/12/16/24; nút xanh0369A1, bo12; danh sách trắng bo16 trên nềnF4F7FA. Dùng lại font Be Vietnam Pro và Material Symbols Outlined local.
- Tab Khu vực là danh sách riêng của tài khoản. Khách thấy lời mời đăng nhập và “Khám phá khu vực” mở danh mục công khai. Các route chi tiết/picker dùng Navigator của shell, bottom bar vẫn giữ5 mục.
- Chọn để theo dõi chỉ xảy ra trong picker saveMode. Picker thời tiết vẫn chỉ chọn để xem. Kết quả đã theo dõi được ghi rõ và không chọn lại.
- `FollowedAreasViewModel` sở hữu danh sách, trạng thái ghi và các trạng thái thời tiết riêng. View không gọi HTTP. Tối đa4 yêu cầu thời tiết trong mỗi batch; xử lý request cũ, ID thời tiết sai, dispose/đổi phiên và undo sau đăng xuất.
- Bỏ theo dõi chỉ xóa dòng sau DELETE thành công. “Hoàn tác” gọi lại PUT, không chỉ khôi phục giao diện. Sau PUT/DELETE, GET lấy lại danh sách/thứ tự/followedAt thật; lỗi GET không bị coi là lỗi ghi hoặc tự gửi PUT lần nữa.
- API: GET `/api/v1/me/followed-areas`, PUT/DELETE `/api/v1/me/followed-areas/{areaId}`, GET `/api/v1/weather/current?areaId=...`, GET `/api/v1/areas?search=...`. Ba API theo dõi yêu cầu phiên, các API đọc công khai không gửi token.
- Contract follow có id/parentId/code/name/level/followedAt, không có tọa độ. Không suy luận thiếu tọa độ trong response này là không có thời tiết. HTTP422 current được hiển thị là chưa cấu hình tọa độ; thiếu số đo giữ dấu—, không đổi thành0.
- Khác mẫu: số liệu runtime lấy API thật; bỏ nhãn dữ liệu minh họa trong app. Dòng thời tiết có ngày và cả thời điểm số liệu/cập nhật/nguồn từ response để tránh hiểu dữ liệu cũ là mới.
- Màn Tổng quan khu vực đầy đủ, community feed theo địa phương và đăng ký push nằm ngoài đợt này. Dòng danh sách mở chi tiết cơ bản hiện có, có nút chuyển Main theo đúng areaId.

Kiểm tra Android:

```powershell
$env:ANDROID_HOME="C:\Users\ADMIN\AppData\Local\Android\Sdk"
$env:FLOODAI_TEST_DEVICE="emulator-5556"
flutter drive --driver=test_driver/weather_main.dart --target=integration_test/followed_areas_test.dart -d emulator-5556 --dart-define=API_BASE_URL=http://10.0.2.2:5289
```

Test này đọc backend thật cho guest/danh mục; trạng thái đăng nhập và thao tác ghi dùng MockClient **chỉ trong integration_test** để không tạo tài khoản hoặc sửa dữ liệu người dùng. Ảnh có hậu tố `-live` hoặc `-fixture` tại `build/ui-check/`. Không coi fixture là bằng chứng PUT/DELETE đã chạy trên Supabase thật. Kết quả thực tế của lần chạy gần nhất ghi trong PROGRESS.md.
