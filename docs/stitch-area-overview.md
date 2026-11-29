# Tổng quan khu vực

Tham chiếu: https://stitch.google.com/projects/10365538413880413187 , màn “Tổng quan khu vực”. Đọc nội dung/style DOM và ảnh canvas trước khi sửa source.

- Header tên khu vực/back/follow; thẻ thời tiết photographic gọn; cộng đồng trên nền sáng; hai preview đầu; “Xem tất cả bài viết”; dùng bottom bar shell hiện có. Không lặp dự báo7 ngày trong tổng quan.
- `AreaOverviewViewModel` giữ hai section thời tiết/bài viết với loading/error/data/revision riêng. Retry một section không gọi section còn lại. Response trễ/dispose không ghi đè trạng thái. Refresh cùng khu vực có thể giữ dữ liệu trước đó kèm lỗi và timestamp thật.
- Mở từ danh sách theo dõi hoặc danh mục guest. Nút dự báo chuyển Main đúng areaId; nút xem tất cả chuyển tab Cộng đồng với bộ lọc/name của khu vực. Không suy ra lưu vực sông.
- Follow dùng chung FollowedAreasViewModel, xác nhận PUT/DELETE rồi cập nhật danh sách. Guest được chuyển Cá nhân để đăng nhập; không tự theo dõi sau đăng nhập. Lỗi đọc trạng thái follow không bị coi là chưa theo dõi; người dùng có nút thử lại.
- Hai preview dùng GET `/api/v1/areas/{areaId}/posts?page=1&pageSize=2`. Backend gồm khu vực gốc và tất cả khu vực con đang active; không loại bài khu vực con bằng cách so post.areaId == area.id.
- Public feed/detail chỉ chấp nhận moderationStatus APPROVED. Đã duyệt nội dung không đồng nghĩa xác minh khoa học. Không dùng dữ liệu Stitch thay nội dung API.
- `CommunityPostCard` dùng lại trong tab Cộng đồng: tác giả/type đúng enum hiện có/title/excerpt/media nếu có/observedAt/publishedAt. Không có createdAt trong contract, nên ghi “Xuất bản” thay “Đăng lúc”. Thời điểm cộng đồng hiển thị ngày/giờ và nhãn UTC rõ ràng; không tự gán timezone thời tiết cho bài cộng đồng.
- Tap preview chọn tab Cộng đồng và mở route đọc bài công khai; Back về đúng tổng quan đã mở. Fetch lại GET `/api/v1/posts/{id}`. Không tin preview cũ nếu detail404 hoặc trả status không công khai. Route hiện đọc nội dung/ảnh; bình luận, report, composer và full design Chi tiết bài viết sẽ làm ở bước riêng.
- Ảnh GET `/api/v1/posts/{postId}/media/{mediaId}`, tải qua PostPhotoViewModel. Thumbnail16:9, ảnh ở route đọc giữ tỉ lệ tự nhiên; loading/error/retry riêng, không thay bằng ảnh stock. Giải mã ảnh hỏng có fallback gọn và nút tải lại. Chưa có API ảnh thật công khai trong database để xác minh live media.
- Ảnh thời tiết dùng asset/mapping ngàyđêm/fallback chung; ghi minh họa, không camera địa phương. Thiếu nhiệt độ giữ—, không0. Có nguồn/validAt/fetchedAt API.
- Chữ lớn và tên dài: header có thể xuống dòng, follow chuyển hàng ở màn hẹp/chữ lớn; nội dung cuộn và chừa bottom bar/safe area. So mẫu Stitch, thẻ cao hơn do thêm ngày/nguồn/thời điểm số liệu.

Kiểm tra Android:

```powershell
$env:ANDROID_HOME="C:\Users\ADMIN\AppData\Local\Android\Sdk"
$env:FLOODAI_TEST_DEVICE="emulator-5556"
flutter drive --driver=test_driver/weather_main.dart --target=integration_test/area_overview_test.dart -d emulator-5556 --dart-define=API_BASE_URL=http://10.0.2.2:5289
```

Ảnh `overview-live` và `overview-community-live` dùng dữ liệu public backend thật; `overview-fixture`, `overview-error-fixture`, `overview-post-fixture` dùng MockClient chỉ trong test. Không đăng ký tài khoản hoặc ghi Supabase để tạo nội dung mẫu. Kết quả lần kiểm tra gần nhất ở PROGRESS.md.
