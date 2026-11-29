# Chi tiết bài viết và bình luận

Tiếp tục project Flutter hiện có theo MVVM, đọc màn **Chi tiết bài viết** của [Stitch](https://stitch.google.com/projects/10365538413880413187) trước khi sửa. Giữ API client, cấu hình, session và shell năm tab.

## Giao diện

- App bar Bài viết, tác giả, thời gian xuất bản, badge loại, nhãn thông tin cộng đồng chưa xác minh khoa học, tiêu đề, tên khu vực, thời gian ghi nhận và nội dung đầy đủ.
- Ảnh đính kèm tải riêng; Xem ảnh lớn mở route Flutter có thu phóng và nút đặt lại. Bottom navigation vẫn hiển thị, tab Cộng đồng active. Lỗi ảnh có retry độc lập.
- Bình luận công khai phân trang, lỗi trang sau/retry độc lập, không bịa tổng số. Nhãn “Đã tải N” chỉ đếm các bản ghi thực sự tải được.
- Form khách mời đăng nhập; người đăng nhập gửi 1–2000 ký tự, xem phản hồi riêng và Bình luận của tôi. Bản nháp có xác nhận trước khi Back hoặc đổi tab, khóa thao tác rời trong lúc gửi.
- Menu báo cáo dùng chung cho bài và bình luận, gửi đúng một target; báo cáo không tự gỡ nội dung.

## API và khác biệt với mẫu

| API | Mục đích |
| --- | --- |
| GET /api/v1/posts/{id} | Bài công khai |
| GET /api/v1/areas | Tên khu vực theo areaId |
| GET /api/v1/posts/{id}/media/{mediaId} | Ảnh thumbnail và ảnh thu phóng |
| GET /api/v1/posts/{id}/comments?page={page} | Bình luận công khai |
| POST /api/v1/posts/{id}/comments | Gửi bình luận có phiên |
| GET /api/v1/me/comments?page={page} | Danh sách riêng theo tài khoản |
| GET /api/v1/me/comments/{id} | Kiểm tra lại phản hồi vừa gửi |
| POST /api/v1/content-reports | Báo cáo postId hoặc commentId |

Backend `CommunityCommentsService.CreateAsync` hiện tạo bình luận **APPROVED** và đặt PublishedAt ngay. Mẫu Stitch ghi chờ duyệt; UI theo moderationStatus thực tế: APPROVED báo đã công khai, PENDING báo gửi duyệt và chỉ hiện receipt riêng. Không sửa backend để khớp mẫu. Không có commentCount hoặc createdAt của bài: dùng publishedAt và observedAt đúng ý nghĩa, kèm ngày/UTC.

Receipt được giữ riêng cho đúng chủ phiên khi chưa xuất hiện trong các trang công khai đã tải, không chèn bừa vào trang đầu hoặc làm mất các trang chưa tải. Chỉ public APPROVED được chấp nhận. 404 từ bài hoặc comments ẩn nội dung/form cũ và cho xác minh lại. Request revision, owner/generation và dispose guard chặn response cũ. Kết quả POST không rõ vì mất mạng/timeout/5xx/response sai thì khóa gửi lại và hướng xem Bình luận của tôi; không tự retry gây trùng.

## Kiểm tra

```powershell
dart format --output=none --set-exit-if-changed lib test integration_test test_driver
flutter analyze
flutter test
flutter test test/live_backend_test.dart --dart-define=RUN_LIVE_API=true --dart-define=RUN_LIVE_DATA=true
$env:ANDROID_HOME="C:\Users\ADMIN\AppData\Local\Android\Sdk"
$env:FLOODAI_TEST_DEVICE="emulator-5556"
flutter drive --driver=test_driver/weather_main.dart --target=integration_test/post_details_test.dart -d emulator-5556 --dart-define=API_BASE_URL=http://10.0.2.2:5289
flutter build apk --debug --dart-define=API_BASE_URL=http://10.0.2.2:5289
```

23 unit/widget test mới kiểm tra contract/status, phân trang/race/dedup/retry/404, owner đổi, gửi trùng/kết quả chưa rõ, báo cáo comment, ảnh và route, bản nháp và layout chữ 2x tại 320×640, 390×844, 768×1024 cùng keyboard inset. Android integration dùng Flutter test input adapter (không gõ bàn phím native thủ công), kiểm tra API readonly thật, giao diện populated/media/report/APPROVED/PENDING/error/retry và guard bằng fixture chỉ trong test.

Backend hiện chưa có bài công khai để xác minh populated detail/media/comments thật. Không tạo tài khoản hoặc gửi bài/bình luận/báo cáo lên Supabase trong kiểm thử. Fixture PENDING kiểm tra UI có điều kiện, không chứng minh backend đang duyệt bình luận. Chưa triển khai sửa/xóa bài hoặc bình luận; chưa build iOS trên Windows. Kết quả lệnh và kiểm tra ảnh cuối cùng ghi tại PROGRESS.md.
