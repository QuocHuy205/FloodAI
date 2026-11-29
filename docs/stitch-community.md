# Cộng đồng và luồng gửi duyệt

Thiết kế tham chiếu: https://stitch.google.com/projects/10365538413880413187 , màn Cộng đồng và Đăng bài. Đã đọc DOM/style, nội dung và ảnh canvas trước triển khai.

## Giao diện và điều hướng
- Header24/32 đậm, bộ chọn khu vực bo12; mô tả16/24; bộ lọc ngang dạng pill, primary0369A1; nút Đăng bài; feed nền sáng, card trắng bo16. Be Vietnam Pro/Material Symbols Outlined dùng lại từ theme.
- Header390px có title/selector cùng hàng; màn hẹp/chữ lớn cho xuống hàng. Nội dung cuộn trên shell5 tab, có safe area. Bài của tôi chỉ xuất hiện khi có tài khoản.
- CommunityHeader, CommunityPostCard và PostAttachments là component riêng. Model/repository giữ HTTP; form/platform gallery không gọi HTTP trực tiếp.
- Chọn khu vực dùng picker công khai hiện có; không bắt GPS/login hoặc tự follow. Giữ filter khi đổi khu vực từ picker, reset về Tất cả khi được mở từ tổng quan khu vực.
- Tap card/Xem bài viết dùng route đọc công khai hiện có; bình luận và full màn Chi tiết bài viết chưa triển khai trong đợt này.

## Contract và dữ liệu
- GET `/api/v1/areas` và GET `/api/v1/areas/{id}/posts?page=...&pageSize=20&type=...`.
- Filter đúng contract: FLOOD_REPORT/Ghi nhận ngập, WEATHER_UPDATE/Cập nhật thời tiết, DISCUSSION/Thảo luận, OTHER/Khác. Nhãn Mưa lớn/Ngập đường/Nước dâng trong Stitch không phải enum backend; không bịa mapping hẹp hơn ý nghĩa enum.
- Public feed chỉ chấp nhận APPROVED; feed gồm cả khu vực con theo service backend. Không gán tên tỉnh cho bài khu vực con khi response không có areaName.
- Response không có commentCount hoặc createdAt: không hiển thị số bình luận mẫu; dùng Xem bài viết. Thời điểm ghi nhận và xuất bản tách riêng, hiển thị ngày/giờ UTC rõ ràng.
- Pagination dựa hasNextPage, kiểm tra page/filter/status, gộp không trùng id. Đổi filter/khu vực xóa dòng cũ ngay; revision/dispose guard chống response muộn. Refresh cùng scope có thể giữ bài đã tải và báo lỗi rõ; lỗi trang sau không làm mất các trang trước và retry đúng trang đó.
- Không mock runtime, không tạo bài mẫu khi feed trống/lỗi. Ảnh community chỉ từ media API; stock photo trong integration fixture chỉ là tài sản kiểm thử, không fallback trong app.

## Báo cáo, đăng bài và ảnh
- Menu Báo cáo bài viết: guest chuyển Cá nhân đăng nhập; tài khoản nhập lý do1–1000 ký tự và POST `/api/v1/content-reports`. Gửi thành công không tự gỡ bài. Chặn gửi trùng khi đang xử lý; nếu kết quả POST chưa rõ, không tự gửi lại.
- Đăng bài yêu cầu tài khoản. Form chọn khu vực/type, tiêu đề≤160, nội dung≤5000, thời điểm ghi nhận do người dùng chọn và ảnh tùy chọn. UI giờ nhập theo thiết bị; POST chuyển sang UTC ISO8601. Không tự gán giờ ghi nhận bằng giờ mở form.
- POST `/api/v1/posts` tạo bài chờ duyệt; sau đó POST multipart `/api/v1/posts/{id}/media` cho từng ảnh. Giới hạn thật từ CommunityRules/PostMediaController:5 ảnh, mỗi ảnh5 MiB, JPEG/PNG/WebP. Kiểm tra kích thước/định dạng/header trước đính kèm; server tiếp tục xác thực.
- Dùng [image_picker1.1.2 chính thức](https://pub.dev/packages/image_picker/versions/1.1.2), bản giải được với Flutter3.32.5/Dart3.8.1 hiện có. Chọn từ thư viện, requestFullMetadata=false; bổ sung NSPhotoLibraryUsageDescription cho iOS. Không thêm camera/microphone.
- Android có retrieveLostData khi khởi động; ảnh tìm lại chỉ được đưa vào form khi người dùng chọn khôi phục. Không tuyên bố lưu bản nháp; nội dung form chưa lưu xuyên restart.
- PostComposerViewModel giữ postId và hàng đợi ảnh đã xác nhận; lỗi upload xác định có thể retry phần còn lại, không tạo post lần nữa. Người dùng có thể xác nhận bỏ qua ảnh chưa gửi, không xóa ảnh/bài đã thành công.
- Timeout/mạng/5xx hoặc response hỏng sau POST có thể đã ghi thành công: chặn gửi lại mù quáng, cung cấp Bài của tôi để kiểm tra. Không dùng retry tự động cho create/upload/report không có idempotency key.
- Owner/session generation được kiểm tra trước/sau request; đổi phiên/dispose không tiếp tục upload bằng tài khoản mới. ViewModel form tạo một lần cho route, không tạo lại khi bàn phím/MediaQuery rebuild.
- Form hỏi trước khi mất nội dung qua Back hoặc bottom navigation; đang gửi/chọn ảnh thì chưa rời. Shell giữ một leave guard và một bottom bar.
- Thành công ghi rõ Đã gửi bài viết để duyệt; không thêm pending post vào feed công khai. GET `/api/v1/me/posts` mở Bài của tôi, hiển thị trạng thái thật, số ảnh đã gửi và xem ảnh của chính tài khoản. Màn này là bản đọc cơ bản; edit/delete sẽ làm ở bước riêng.

## Kiểm tra
```powershell
flutter test
flutter test test/live_backend_test.dart --dart-define=RUN_LIVE_API=true --dart-define=RUN_LIVE_DATA=true
$env:ANDROID_HOME="C:\Users\ADMIN\AppData\Local\Android\Sdk"
$env:FLOODAI_TEST_DEVICE="emulator-5556"
flutter drive --driver=test_driver/weather_main.dart --target=integration_test/community_test.dart -d emulator-5556 --dart-define=API_BASE_URL=http://10.0.2.2:5289
```
Ảnh `community-empty-live` đọc backend thật; các ảnh có hậu tố fixture kiểm tra feed có bài, ảnh, filter, page error/retry, report, composer, pending. Các POST/authenticated flow và gallery được giả lập chỉ trong test; chưa thực hiện ghi Supabase hoặc thao tác Photo Picker hệ điều hành bằng tài khoản/ảnh người dùng. Không coi fixture là chứng cứ ghi thật. Chưa kiểm thử iOS trên Windows hay Android bị hệ điều hành hủy Activity khi chọn ảnh. Kết quả chạy cuối ở PROGRESS.md.
