> Cập nhật 29/11/2026: Sông ngòi dùng module `flow` MVVM với GloFAS Direct. Phần mô tả Văn Úc/quan trắc/dự báo lịch sử bên dưới là lịch sử triển khai, không còn là luồng đang hoạt động. Xem [contract hiện tại](glofas-mobile.md).

# Kiến trúc MVVM theo feature

## Luồng phụ thuộc

```text
View → ViewModel → Repository → ApiClient → backend ASP.NET Core
           ↓            ↓
      trạng thái UI   Model typed
```

- **Model:** dữ liệu từ DTO, nullable giữ đúng ý nghĩa; JSON chỉ tồn tại ở biên serialization. Không thay null bằng 0, không suy ra đơn vị m/cm hoặc trạng thái thời tiết khi thiếu dữ liệu.
- **View:** Flutter widgets, controller nhập liệu và điều hướng thuần UI. Quan sát ViewModel qua `ListenableBuilder`. Không import HTTP client hay tự ghép URL gọi mạng.
- **ViewModel:** `ChangeNotifier`, trạng thái busy/error/data, xử lý thao tác và orchestration. `ViewModel.load` dùng phiên bản request để bỏ kết quả cũ sau khi đổi lựa chọn hoặc dispose. Dependency truyền qua constructor để kiểm thử.
- **Repository:** endpoint, query/body và giải mã model; không phụ thuộc BuildContext hay widget. Không biết bottom bar, dialog hoặc màu sắc.
- **ApiClient:** vận chuyển HTTP, header Bearer khi cần, multipart, binary, timeout, lỗi ProblemDetails. Không tự retry POST vì có thể tạo trùng bài hoặc lượt dự báo.
- **SessionController:** trạng thái xuyên feature, token secure storage, user/role, expiry và cleanup. `AuthRepository` quản lý contract tài khoản, ProfileViewModel quản lý thao tác của màn hồ sơ. Token không lưu vào JSON model cache hoặc log.
- **AppDependencies:** composition root, một API client và các repository dùng chung; mỗi ViewModel được tạo/dispose theo vòng đời View/shell. Chưa cần framework DI hoặc use-case layer riêng cho từng endpoint.

## Navigation và dữ liệu cá nhân

`AppShell` có đúng một NavigationBar: Thời tiết, Khu vực, Cộng đồng, Sông ngòi, Cá nhân. Mỗi tab sở hữu Navigator và stack riêng trong IndexedStack. Màn con được push vào Navigator của tab, vì vậy picker giữ tab mở nó và bottom bar luôn ở shell. Dùng NavigatorPopHandler cho Back hệ thống.

Session thay đổi generation khi đăng nhập/đăng xuất/401, tạo lại shell và dispose ViewModel cũ. Repository hiện không cache dữ liệu cá nhân. Khi bổ sung cache hoặc ViewModel cấp app cần đăng ký xóa dữ liệu theo session; không giữ bài riêng của người dùng trước.

## Quy ước mở rộng feature

1. Đọc controller/DTO/validation và xác minh đường dẫn thật.
2. Thêm model/request typed vào `models/`; không truyền Map tùy ý qua toàn UI.
3. Thêm phương thức Repository, dùng ApiClient đã inject.
4. Thêm ViewModel cho trạng thái và hành vi, bắt lỗi có kiểu và khóa submit trùng.
5. Thêm View bên trong shell của tab phù hợp; đưa design token vào theme/shared khi thực sự dùng chung.
6. Kiểm thử nhánh nghiệp vụ quan trọng và chạy analyze/build.

Model hiện giữ timestamp quan trắc/dự báo **source-local dạng chuỗi** để không vô tình chuyển qua timezone của điện thoại. Thời điểm cộng đồng có offset được gửi UTC ISO8601. Thời tiết định dạng bằng intl và timezone theo timeZone của API; không chuyển qua múi giờ thiết bị. validAt, fetchedAt và date của daily giữ đúng ngữ nghĩa.

## Contract và giới hạn

- Không có refresh endpoint: 401 kết thúc phiên; 403 báo thiếu quyền và giữ phiên. 401 từ request token cũ không được xóa token mới.
- Đăng ký trả Account, không trả token; người dùng cần đăng nhập sau đăng ký.
- Phân trang đọc `hasNextPage`, không suy đoán dựa trên độ dài trang.
- Đăng bài và upload là hai bước. Composer ViewModel đã giữ kết quả từng phần. UI sau này cần xác nhận rời form bẩn và cho phép thử lại ảnh; timeout sau POST tạo bài vẫn cần thông báo trạng thái chưa rõ thay vì tự gửi lại mù quáng.
- Bài pending dùng `/me/posts/{id}`. Không dùng endpoint công khai để giả định đọc bài chờ duyệt.
- Dự báo lịch sử chỉ gọi backend, không gọi Python từ app. Chưa triển khai replay và biểu đồ; bước sau phải xử lý khoảng thiếu, chất lượng, đơn vị và nhãn lịch sử theo contract.
- AdminRepository có kiểm duyệt, báo cáo, lịch sử và khóa tài khoản. Backend vẫn là nơi quyết định quyền. UI quản trị và repository catalog/models/thresholds sẽ thực hiện khi chốt thiết kế/phạm vi tiếp theo.
- Chưa có API simulations, CRUD nhánh sông hoặc danh sách/chi tiết user quản trị trong controller đã đọc. Không tạo URL giả cho các chức năng này.

## Thư viện

- State management: `ChangeNotifier` + `ListenableBuilder` của Flutter, phù hợp quy mô nền tảng hiện tại.
- Navigation: Navigator lồng trong shell, không cần package routing ở giai đoạn này.
- HTTP: `http`; multipart MIME: `http_parser`.
- Token: `flutter_secure_storage` cho Android/iOS.
- Ngôn ngữ UI: `flutter_localizations` của SDK, locale `vi`.
- Trình bày thời tiết: intl/timezone; font Be Vietnam Pro và Material Symbols Outlined local, không gọi font server ở runtime. Image picker đã thêm ở bước Cộng đồng qua GalleryImageSelector; biểu đồ chưa triển khai. `pubspec.lock` khóa bộ dependency đã giải được với Dart 3.8.1, không nâng cấp SDK để chạy theo phiên bản package mới nhất.


## Tổng quan khu vực
AreaOverviewViewModel quản lý weather/posts độc lập; dùng FollowedAreasViewModel chung với danh sách để đồng bộ follow. AppShell điều phối openArea/onWeather/onCommunity, giữ Navigator từng tab. CommunityPostCard tái sử dụng ở preview và feed; PostDetailsViewModel/PostPhotoViewModel tải nội dung/ảnh công khai, có dispose/version guard. View không gọi HTTP trực tiếp.


## Feed và gửi duyệt Cộng đồng
CommunityViewModel giữ scope area/type, trạng thái trang đầu/trang sau và revision riêng; không phụ thuộc HTTP trong Widget. CommunityHeader/PostAttachments là UI tái sử dụng; CommunityPostCard dùng chung với overview. ReportViewModel và PostComposerViewModel bảo vệ gửi trùng/kết quả chưa rõ/owner đổi; MyPostsViewModel chỉ đọc danh sách cá nhân. GalleryImageSelector là adapter image_picker (có thể thay bằng fixture trong test). AppShell điều phối các route và leave guard cho bản nháp, giữ shell5 tab. Callback openArea từ tổng quan truyền Area thật cho composer, không tạo metadata giả.


## Chi tiết bài viết và bình luận
PostDetailsViewModel tải bài/tên khu vực độc lập; PostCommentsViewModel quản lý public pagination, receipt riêng theo owner/generation, submit có trạng thái chưa rõ và revalidation riêng. MyCommentsViewModel đọc danh sách cá nhân. CommentTile/CommentForm/PostDetailContent/PostPhoto là các component riêng; PostImageView dùng InteractiveViewer trong Navigator của tab Cộng đồng. View không tự gọi HTTP. ReportViewModel hỗ trợ đúng một postId/commentId. LeaveGuard ở core/navigation dùng chung cho bản nháp bài và bình luận, AppShell điều phối đổi tab.

APPROVED/PENDING lấy từ response, không áp trạng thái mẫu Stitch lên backend. Public comments không có total: chỉ đếm số đã tải. 404 ẩn bài/form cũ; phiên đổi xóa draft/receipt; POST chưa xác nhận khóa gửi lặp và cung cấp route cá nhân để kiểm tra. Xem docs/stitch-post-details.md.


## Danh sách Sông ngòi
HydrologyViewModel quản lý basins, groups, query/filter và hỗ trợ dự báo theo stationId. Catalog có revision, group/model retry có version, fan-out giới hạn theo batch. Mỗi group/model lỗi độc lập; lỗi model không quy thành hỗ trợ rỗng. Search cục bộ trên danh mục đã tải, gấp dấu tiếng Việt và token; chưa có endpoint search hoặc branch để gọi. RiverHeader/RiverStationTile tách component. AppShell tải khi chọn tab3 lần đầu, giữ Navigator/state khi đổi tab.

StationInfoViewModel quản lý metrics/models song song, lỗi/retry riêng và chống response trễ/dispose. Route Thông tin trạm chỉ có metadata/catalog support; chưa có biểu đồ quan trắc/forecast/replay/follow UI. Ở bước Chi tiết trạm bên dưới, route đã đọc observations; predict còn bước riêng. Không claim live data chỉ vì có model. Xem docs/stitch-rivers.md.


## Chi tiết trạm và biểu đồ lịch sử
StationInfoView giữ metadata/models/metrics riêng, phối hợp StationHistoryViewModel cho query/date/range/page/selection và StationSaveViewModel cho trạng thái theo session. StationHistorySection tách controls/summary/provenance, ObservationChart vẽ Flutter CustomPainter. observation_presentation giữ floating source clock trong UTC container để tính khoảng, không chuyển timestamp sang múi giờ điện thoại. History revision ngăn metric/range/page cũ cập nhật; response phải đúng scope và thứ tự. Save identity/generation/serial-write bảo vệ đổi phiên; unknown outcome bắt đọc lại trước thao tác mới, không auto-write sau đăng nhập.

Quality chỉ map các enum trong ObservationQuality backend; không suy ra thực đo/ước tính từ mẫu. Renderer chỉ nối point1h cùng source/quality, thể hiện khoảng rỗng và phần chưa tải riêng; không nội suy/zero-fill. API chưa có coverage/cadence/unit verification, không tự suy diễn các giá trị đó. Chi tiết docs/stitch-station-history.md.


## Dự báo lịch sử
HistoricalForecastViewModel quản lý model support/issue/runningIssue/result/query scope, serializes POST và bỏ response cũ. Reference GET có version/paging/error riêng, chỉ lấy mực nước đúng nguồn trước hoặc tại issue; không truyền quan trắc cho POST. Comparison/horizon selection chỉ state UI. ForecastResults/ForecastChart tách widget; ForecastChart vẽ giờ gốc phân chia/12h tham chiếu cuối/mốc dự báo/ngưỡng nghiên cứu/observed markers. HistoricalForecast model giữ bundle/input hash và metadata thật.

Repository validate giờ nguồn trong UTC container để tránh DST máy; client/config/session không đổi. Route mở trong Navigator3, giữ bottom bar/Back và trạm/issue gốc. Thiếu worker/bundle là hạn chế môi trường: không tạo200 giả hoặc fallback mẫu trong lib. Phát lại còn bước riêng. Docs/stitch-historical-forecast.md có API/trạng thái/lệnh test và opt-in live success (tạo forecast run).
