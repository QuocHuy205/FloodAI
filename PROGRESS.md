# FloodAI Flutter — tiến độ

## Yêu cầu và trạng thái đã xác minh
- Dự án hiện có: D:\HOC_TAP\nam_4\DACN2\FloodAFrontend, Dart package flood_ai, Flutter3.32.5/Dart3.8.1, Android/iOS, MVVM theo feature. Frontend chưa có Git riêng. Không tạo lại dự án.
- Backend: D:\HOC_TAP\nam_4\DACN2\FloodAIBackend. Supabase đã kết nối; Swagger của task trước đang hoạt động. Không sửa backend trong đợt UI này, giữ nguyên client/session/config/repository đã chạy được.
- Phạm vi mới nhất: theme/component, application shell5 tab, Main Thời tiết, chọn/tìm khu vực, loading/error/missing/retry. Các feature khác không mở rộng.
- Stitch: https://stitch.google.com/projects/10365538413880413187 . Đã đọc Main, picker và design system qua Chrome sau khi người dùng tự xác nhận điều khoản. Không xem dữ liệu mẫu/ảnh thiết kế là chức năng đã có.

## Đã hoàn thành đợt Main
- Theme đúng tokens; Be Vietnam Pro local400/500/600/700 và Material Symbols Outlined local (giấy phép kèm asset). Spacing4/8/12/16/24/32/48, control12, surface16, touch>=48, nội dung tiếng Việt.
- Main tách LocationSelector, CurrentWeatherSection/MetricTile, HourlyForecastSection, DailyForecastSection, WeatherSource, WeatherLoading và WeatherBackground. Một ảnh liên tục đến hết hourly; daily/source nền sáng. Responsive reading width768.
- Ảnh mưa từ Stitch; ảnh nắng/mây/đêm bổ sung, ánh xạ weatherCode/isDay, mã/ngàyđêm không rõ hoặc ảnh lỗi dùng gradient trung tính. Ảnh chỉ minh họa, không camera hoặc cảnh báo.
- Custom bottom bar duy nhất có5 icon/nhãn/gạch xanh active, safe area. Giữ các Navigator hiện có; picker/chi tiết/xác thực không tạo bottom bar thứ hai.
- Picker dùng search API có debounce350ms, xóa từ khóa, đang xem, loading/error/empty/retry giữ query; invalidate response cũ ngay khi gõ. Chọn để xem không gọi follow.
- WeatherViewModel: current/forecast thành công độc lập; refresh cùng khu vực giữ dữ liệu trước đó kèm timestamp/thông báo khi lỗi; đổi khu vực xóa dữ liệu cũ ngay; chống response trễ và sai areaId. Chưa lưu cache thời tiết xuyên lần mở app.
- Dữ liệu thật từ GET /api/v1/areas, /weather/current và /weather/forecast. Không mock hoặc dùng mẫu Đà Nẵng. ValidAt/fetchedAt và timezone tách rõ, hiển thị số Việt Nam. Current mưa có intervalSeconds900 nên ghi15 phút. Khả năng mưa lấy hourly trùng giờ current và ghi rõ dự báo. Không thay nullable bằng0.

## Kiểm tra thực tế
- dart format --output=none --set-exit-if-changed lib test integration_test test_driver: 66 file,0 thay đổi.
- flutter analyze: No issues found.
- flutter test:29 unit/widget test qua,3 live test bỏ qua mặc định. Bao gồm race/search/retry/partial failure/mismatch areaId/missing, layout390x844/320x640/768x1024 với chữ1x/2x, keyboard và fallback ảnh.
- flutter test test/live_backend_test.dart --dart-define=RUN_LIVE_API=true --dart-define=RUN_LIVE_DATA=true:3/3 qua, backend thật.
- Đã tạo AVD kiểm thử FloodAI_UI riêng từ image Android36 có sẵn, data8GiB; không xóa/sửa dữ liệu Pixel_9 cũ vốn thiếu dung lượng. Chạy ở emulator-5556, viewport390x844.
- flutter drive --driver=test_driver/weather_main.dart --target=integration_test/weather_main_test.dart -d emulator-5556 --dart-define=API_BASE_URL=http://10.0.2.2:5289: lượt cuối exit0, All tests passed; picker -> chọn dữ liệu thật -> Main -> cuộn daily/source, bottom bar giữ nguyên. Không ghi database.
- Đã mở và kiểm tra trực quan4 ảnh PNG hoàn chỉnh trong build/ui-check: weather-main, weather-picker, weather-daily, weather-source. So cấu trúc với canvas Stitch; sau ảnh đầu đã sửa daily compact và safe area khi cuộn. Driver có retry/kiểm tra PNG vì ADB từng tạm offline khi xuất ảnh.
- APK debug ứng dụng chính (lib/main.dart) đã build thành công; không bàn giao APK integration test. Không build iOS trên Windows.

## Khác thiết kế có chủ đích và phần còn lại
- UI thật hiện là Hải Phòng banđêm theo API; ảnh và số liệu khác mẫu mưa Đà Nẵng. Thêm ngày vào hourly/daily, timestamp số liệu và khoảng đo mưa để không hiểu sai. Font/icon đúng family của thiết kế.
- Chưa chọn địa phương thì hiện màn rỗng có nút chọn, không tự gán địa phương mẫu. Mã/đơn vị/dữ liệu thiếu giữ đúng contract. Không thêm banner cảnh báo, map hoặc feed ngoài Main được yêu cầu.
- UI các tab ngoài Main/picker vẫn ở mức trước đó; chưa hoàn thiện community/composer/media/follow, chart/replay hoặc admin. Không coi các màn đó là xong chỉ vì Stitch có mẫu.
- Backup trước sửa: build/source-backups/weather-20261127-234431 (file .bak). Không tự xóa source người dùng.
- Tài liệu: README.md, docs/architecture.md, docs/stitch-weather.md, assets/weather/SOURCES.md. Bước kế tiếp chờ người dùng chọn; không tự mở rộng phạm vi.


## Khu vực theo dõi — hoàn thành triển khai
- Người dùng đồng ý làm tiếp màn Khu vực theo dõi. Đã đọc lại source, git status/log backend và màn Stitch tương ứng trước khi sửa; không khởi tạo lại frontend. Repo backend cũ D:/Repo/flood ai/backend không còn trên máy, dùng repo thực tế D:/HOC_TAP/nam_4/DACN2/FloodAIBackend.
- Giữ client/session/config và MVVM. Thêm FollowedArea (followedAt đúng contract, không suy diễn thiếu tọa độ thành không hỗ trợ thời tiết), FollowedAreasViewModel, FollowedAreasView và FollowedAreaTile.
- Tab Khu vực hiển thị danh sách theo tài khoản; guest có đăng nhập/khám phá công khai. Thêm qua picker saveMode, ghi rõ/chặn kết quả đã theo dõi; picker Main vẫn chỉ chọn để xem.
- GET/PUT/DELETE me/followed-areas; GET weather/current từng dòng; GET areas/search trong picker. Đối chiếu controller/service, schema OpenAPI live và current response thật. Không thay backend.
- Loading/empty/list error/per-row error/retry/refresh; số đo thiếu giữ—, HTTP422 ghi chưa cấu hình tọa độ; không có fallback dữ liệu mẫu. Có thời điểm số liệu/cập nhật/nguồn theo API.
- Bỏ theo dõi sau DELETE204, snackbar hoàn tác gọi PUT thật qua repository, rồi GET danh sách chính xác. Lỗi reload sau ghi thành công được báo riêng, không tự gửi lại PUT. Chống request sai thứ tự/areaId sai và kết quả/undo thuộc phiên cũ; tối đa4 weather request trong mỗi batch.
- Giữ bottom bar5 mục trên picker/chi tiết. Dòng mở chi tiết cơ bản và nút chuyển Main đúng areaId. Tổng quan khu vực đầy đủ/community theo địa phương/push ngoài phạm vi, chưa đánh dấu hoàn thành.

## Kiểm tra đợt Khu vực theo dõi
- flutter analyze: No issues found. Format lib/test/integration_test/test_driver (72 file).
- flutter test:43 unit/widget test qua,3 live test bỏ qua mặc định.14 test mới bao gồm follow/unfollow/undo, duplicate, partial write/reload, guest/restore, stale list,401/logout/dispose, row error/retry/missing/mismatch, refresh lỗi còn weather pending, batch4, shell/picker/detail và chữ2x với390x844/320x640/768x1024.
- flutter test test/live_backend_test.dart --dart-define=RUN_LIVE_API=true --dart-define=RUN_LIVE_DATA=true:3/3 qua. Backend local và AVD FloodAI_UI được khởi động lại vì không còn chạy ở đầu phiên; areas trả Hải Phòng, guest GET me/followed-areas401.
- flutter drive --driver=test_driver/weather_main.dart --target=integration_test/followed_areas_test.dart -d emulator-5556 --dart-define=API_BASE_URL=http://10.0.2.2:5289: exit0, All tests passed. Guest/danh mục đọc backend thật; authenticated/error/remove/undo/picker duplicate/đổi Main dùng MockClient chỉ trong integration_test, không có mock runtime ở lib.
- Đã mở và xem5 ảnh PNG hoàn chỉnh build/ui-check/followed-{guest-live,catalog-live,error-fixture,list-fixture,undo-fixture}. So với canvas Stitch: cấu trúc/token/font/icon đúng, snackbar nằm trên bottom bar, nội dung không bị che. Dòng cao hơn mẫu do thêm ngày/nguồn/cả validAt và fetchedAt.
- Chưa thử PUT/DELETE trên Supabase thật vì chưa có tài khoản kiểm thử được cung cấp; không tự tạo account hoặc sửa dữ liệu tài khoản người dùng. Việc test fixture không thay thế xác minh ghi thật.
- Backup trước sửa: build/source-backups/followed-20261128-125549 (.bak). Tài liệu: docs/stitch-followed-areas.md và README.
- flutter build apk --debug --dart-define=API_BASE_URL=http://10.0.2.2:5289: thành công, APK ứng dụng chính tại build/app/outputs/flutter-apk/app-debug.apk (không phải APK integration). Chưa build iOS trên Windows. Bước kế tiếp chờ người dùng chọn.


## Tổng quan khu vực — hoàn thành
- Người dùng đồng ý làm tiếp Tổng quan khu vực. Đọc lại PROGRESS/source, git status/log backend và màn Stitch cùng tên (DOM/style + ảnh canvas) trước sửa. Giữ client/config/session và shell/MVVM; backend không thay đổi.
- Thêm AreaOverviewViewModel với weather/posts độc lập, thẻ AreaWeatherSummary dùng ảnh/mã/ngàyđêm/fallback chung, tên/back/follow và hai CommunityPostCard mới nhất. Dữ liệu thiếu không0, HTTP lỗi không chuyển sang mẫu.
- Follow dùng chung model danh sách; guest sang Cá nhân, không tự follow sau đăng nhập. Lỗi tải trạng thái follow có retry thay vì suy ra chưa theo dõi.
- Mở overview từ danh sách theo dõi hoặc danh mục công khai. Dự báo chọn đúng Main areaId, view-all mở Community đúng bộ lọc/tên. Preview mở detail công khai ở tab Cộng đồng; Back về tổng quan nguồn, các tab vẫn giữ một bottom bar.
- Public feed/detail kiểm tra APPROVED; detail luôn fetch lại và bỏ nội dung cũ nếu404/không công khai. CommunityPostCard tái sử dụng ở feed. Route đọc bài mới có nội dung/ảnh, chưa có comments/report/composer/full Stitch Chi tiết bài viết.
- API: GET areas, weather/current?areaId, areas/{id}/posts?page=1&pageSize=2, posts/{id}, posts/{id}/media/{mediaId}; giữ GET/PUT/DELETE me/followed-areas. Feed backend gồm cả hậu duệ hành chính; không tự loại bài có areaId con. Contract không có createdAt, nên ghi Xuất bản theo publishedAt; observedAt riêng. Community timestamp có UTC, weather dùng timeZone response.
- PostPhotoViewModel tải ảnh độc lập, thumbnail16:9, detail giữ tỉ lệ; HTTP/decode error/retry riêng, decoder fallback không tràn khi chữ lớn. Không dùng ảnh stock thay ảnh bài viết.

## Kiểm chứng Tổng quan khu vực
- Format82 file; flutter analyze No issues found.
- flutter test:57 unit/widget test qua,4 live test bỏ qua mặc định.14 test mới gồm partial failure/retry độc lập/stale/mismatch/dispose, bài chưa duyệt/đã gỡ, guest/follow/undo, imageHTTP/decode error, các route và layout chữ2x390x844/320x640/768x1024.
- flutter test test/live_backend_test.dart --dart-define=RUN_LIVE_API=true --dart-define=RUN_LIVE_DATA=true:4/4 qua. GET areas/1/posts?pageSize=2 thực tế trả page1/items[]; chưa có bài/ảnh công khai để kiểm chứng live detail/media. Không tạo tài khoản hoặc nội dung database để lấp mẫu.
- Android integration_test/area_overview_test.dart qua ở phiên bản cuối, exit0: guest catalog → overview dữ liệu thật → Community đúng khu vực; fixture kiểm tra weather error/retry, preview → detail tab Cộng đồng → Back đúng overview → Main. Driver lưu5 PNG hoàn chỉnh.
- Đã xem5 ảnh build/ui-check/overview-{live,community-live,fixture,error-fixture,post-fixture} đối chiếu Stitch; xem lại post/live bản cuối, xác nhận tab Cộng đồng active trên detail và Khu vực active trên overview. Bottom bar/safe area không che nội dung, thumbnail/hero/component là Flutter widgets.
- Có thêm ngày/nguồn/validAt/fetchedAt so mẫu, các thẻ cao hơn. Bài thật rỗng hiển thị empty; ảnh populated/error/detail là fixture chỉ trong test. Chưa xác minh follow writes, published detail/media trên Supabase thật vì không có tài khoản/nội dung kiểm thử.
- Backup trước sửa: build/source-backups/overview-20261128-131325 (.bak). docs/stitch-area-overview.md, README và docs/architecture.md đã cập nhật.
- Format --output=none --set-exit-if-changed:82 file,0 đổi. APK ứng dụng chính build apk --debug --dart-define=API_BASE_URL=http://10.0.2.2:5289 thành công tại build/app/outputs/flutter-apk/app-debug.apk (không phải APK integration). Chưa build iOS trên Windows. Bước tiếp theo chờ người dùng chọn.


## Cộng đồng — hoàn thành triển khai
- Người dùng đồng ý bước Cộng đồng. Đọc source/PROGRESS/git status/log backend và Stitch Cộng đồng/Đăng bài trước sửa; giữ backend/client/config/session/MVVM.
- Feed có header/selector, filter ngang đúng4 enum backend, nút Đăng bài, card/ảnh/media và menu báo cáo, loading/empty/error/retry/refresh/phân trang. Không bịa nhãn loại mưa lớn/ngập đường/nước dâng hoặc commentCount; Xem bài viết mở route công khai hiện có. Giữ bottom navigation/safe area.
- CommunityViewModel quản lý request revision, scope area/type và lỗi trang sau riêng; chống response trễ, dedup, kiểm tra page/filter/APPROVED. Giữ filter khi đổi địa phương qua picker, reset All khi mở từ tổng quan. Chọn để xem không follow/GPS.
- Form gửi duyệt có chọn địa phương/type/title/content/observedAt và ảnh tùy chọn; chọn thời điểm rõ ràng, hiển thị giờ thiết bị, POST UTC. Input max160/5000, ảnh5 tấm/5MiB/JPEG-PNG-WebP đúng controller/rules. Chọn ảnh qua image_picker1.1.2 (SDK hiện có), không thêm camera. iOS usage description đã thêm, plist XML hợp lệ.
- CommunityHeader, CommunityPostCard và PostAttachments tách component; ReportViewModel/PostComposerViewModel/MyPostsViewModel/GalleryImageSelector giữ logic tương ứng. Form model tạo một lần cho route, không reset khi keyboard/MediaQuery rebuild.
- AppShell có leave guard: Back/tab đổi khi bẩn hỏi xác nhận; đang gửi/chọn ảnh chưa rời. Bài pending không chèn public feed. Bài của tôi đọc trạng thái, số ảnh thật và xem ảnh đã gửi.
- POST create/upload/report chống gửi trùng; kết quả mạng/timeout/5xx/response không rõ được chặn retry mù quáng và hướng kiểm tra Bài của tôi. Lỗi upload xác định có thể retry phần còn lại hoặc xác nhận bỏ qua, không tạo lại post/xóa phần đã thành công. Guard owner/generation/dispose trước/sau request ngăn upload bằng phiên mới.
- Android retrieveLostData có hook khởi động; chỉ thêm ảnh tìm lại khi người dùng chọn. Không lưu bản nháp xuyên restart, không tự phục hồi nội dung đã nhập. Không upload ảnh người dùng trong lúc kiểm thử.

## Kiểm chứng Cộng đồng
- dart format --output=none --set-exit-if-changed lib test integration_test test_driver:92 file,0 đổi. flutter analyze No issues found.
- flutter test cuối:77 unit/widget test qua,4 live test bỏ qua mặc định.20 test mới gồm filter/race/area/giữ filter, pagination/dedup/error/retry/dispose, public status, report, create/upload không rõ kết quả, session đổi, guest, bản nháp, gửi duyệt, ảnh lỗi/bỏ ảnh và layout chữ2x390x844/320x640/768x1024. Form chữ2x/viewInsets280 cuộn được tới Gửi duyệt.
- flutter test test/live_backend_test.dart --dart-define=RUN_LIVE_API=true --dart-define=RUN_LIVE_DATA=true:4/4 qua; đã thử type query của cả4 enum trên backend thật. Feed Hải Phòng hiện trống nên không có live published detail/media.
- flutter drive --driver=test_driver/weather_main.dart --target=integration_test/community_test.dart -d emulator-5556 --dart-define=API_BASE_URL=http://10.0.2.2:5289: bản cuối exit0, All tests passed. Guest chọn khu vực thật/login invitation; fixture feed/ảnh, page error/retry, filter, report, dirty guard, chọn thời gian, gửi post+multipart ảnh, My Posts PENDING.
- Driver xuất8 PNG hoàn chỉnh community-{empty-live,feed-fixture,page-error-fixture,filter-fixture,report-fixture,composer-fixture,composer-images-fixture,pending-fixture}. Đã xem đủ8 ảnh; sau đó chỉnh header390px về cùng hàng/bo12, giờ nhập theo thiết bị và bỏ snackbar cũ khi mở form; xem lại ảnh feed/form/ảnh bản cuối. Không dùng screenshot làm UI/WebView.
- Authenticated POST/gallery được giả lập chỉ trong test, không ghi Supabase hoặc dùng ảnh/tài khoản người dùng. Chưa thao tác Photo Picker native hoặc hủy Activity thực tế; chưa build/kiểm tra iOS trên Windows.
- Khác mẫu có chủ đích: filter rộng theo enum, không số bình luận giả, timestamp có ngày/UTC; có lối vào Bài của tôi cho tài khoản. Comments/full Chi tiết bài viết, edit/delete chưa làm trong bước này.
- Backup source trước sửa: build/source-backups/community-20261128-134047 (.bak). docs/stitch-community.md, README và docs/architecture.md đã cập nhật.
- flutter build apk --debug --dart-define=API_BASE_URL=http://10.0.2.2:5289: thành công, APK ứng dụng chính tại build/app/outputs/flutter-apk/app-debug.apk (không phải APK integration). Bước tiếp theo chờ người dùng chọn.


## Chi tiết bài viết và bình luận — đang triển khai
- Người dùng đồng ý bước tiếp. Đọc source/PROGRESS/git status/log, AGENTS và Stitch Chi tiết bài viết trước sửa. Giữ backend/client/config/session/shell.
- Phát hiện khác biệt nghiệp vụ: backend CommunityCommentsService.CreateAsync hiện trả APPROVED và PublishedAt ngay; Stitch ghi chờ duyệt. Đã báo người dùng, UI theo trạng thái thật, không đổi backend để khớp thiết kế.
- Đang nối nội dung/ảnh zoom, tên khu vực từ catalog, comments public phân trang, receipt riêng của tác giả, submit/report với owner/uncertain guards và private review. Không bịa commentCount.
- Chưa xác nhận analyze/test/build của bước này. Backup source ở build/source-backups/detail-* (.bak).


## Chi tiết bài viết — mốc source và test
- Hoàn thành source MVVM/route/component cho bài, ảnh zoom, bình luận/public pagination/private receipts/My Comments, report cả hai target, loading/error/retry/404 và guard bản nháp/phiên/gửi trùng. Không sửa backend.
- flutter analyze sạch sau sửa 6 lint braces trong test. flutter test:100 test qua,4 live skip mặc định lúc chạy; thêm case live thứ5 sau đó. Live read suite cuối:5/5 qua (health,401,feed/filter,404 comments,parent và weather/hydrology contracts). Backend feed hiện rỗng nên chưa có bài/comments/ảnh thật.
- 23 test mới đã qua, gồm race/owner/uncertain/status và layout2x/keyboard 3 kích thước. Android integration đang kiểm tra, chưa chốt kết quả/ảnh/build.
- Backup build/source-backups/detail-20261128-150607. Tài liệu docs/stitch-post-details.md, README và architecture đã cập nhật.


## Chi tiết bài viết — mốc Android và hình ảnh
- Android integration đã exit0/All tests passed trên FloodAI_UI emulator-5556: readonly health/comments404 thật; fixture mở detail/ảnh zoom, pagination503/retry, report đúng commentId, gửi APPROVED rồi PENDING, guard bản nháp/Back/route và404. Text input dùng Flutter test adapter để tránh native IME ghi đè văn bản kiểm thử; không tuyên bố đã gõ tay bằng bàn phím thật.
- Đã xuất và xem7 ảnh detail-{header,photo,page-error,report,approved,pending,unavailable}-fixture so Stitch; tab Cộng đồng active/safe area đúng, không overflow. Đang bổ sung ảnh cuối form để kiểm tra vị trí nút Gửi và bỏ snackbar của report khỏi ảnh minh họa.
- Format103file0đổi; analyze sạch; regression cuối100/100 qua,5 live skip mặc định; explicit live suite5/5 qua. Bổ sung xác nhận gửi liên tiếp ở widget test, vẫn qua. APK ứng dụng chính chưa build ở mốc này.


## Chi tiết bài viết và bình luận — hoàn thành
- Hoàn thành bước được đồng ý trong FloodAFrontend hiện có: đọc bài/metadata/tên khu vực/ảnh thu phóng, comments công khai phân trang, gửi theo trạng thái API, receipt và danh sách riêng, report đúng target, loading/empty/error/retry/404. Giữ MVVM/client/config/session/shell5tab, không sửa source backend.
- Đối chiếu Stitch Chi tiết bài viết; nội dung/photo/comments/form tách component. LeaveGuard dùng chung ở core; Back/đổi tab xác nhận bản nháp, đang gửi khóa rời, phiên đổi xóa draft/receipt. Public/private có revision/owner guards; POST không rõ kết quả không retry mù quáng. Không bịa total hoặc dữ liệu mẫu trong lib.
- Khác thiết kế có chủ đích: backend hiện APPROVED ngay khi tạo comment, UI báo công khai theo response; PENDING chỉ hiển thị khi API thực sự trả trạng thái này. Có ngày/UTC và thời gian ghi nhận/xuất bản đúng contract; receipt riêng và route Bình luận của tôi giúp kiểm tra kết quả gửi.
- Format cuối103file0đổi, flutter analyze sạch. Regression cuối100/100 unit/widget qua,5 live skip mặc định; explicit live suite5/5 qua. Widget test có gửi liên tiếp; layout2x/keyboard tại320x640,390x844,768x1024, pagination/race/401/owner/uncertain/report/404 được kiểm tra.
- Android integration bản cuối exit0/All tests passed trên FloodAI_UI emulator-5556: API health/comments404 thật; populated detail/ảnh zoom/report/pagination503retry/gửiAPPROVED-PENDING/bản nháp/Back/unavailable dùng fixture trong test. Input adapter Flutter, chưa tuyên bố bàn phím native thủ công hoặc authenticated writes thật. Không tạo tài khoản hay ghi Supabase.
- Driver xuất8 PNG hoàn chỉnh detail-{header,photo,page-error,report,approved,form,pending,unavailable}-fixture ở build/ui-check. Đã mở/xem đủ8 so Stitch và xem lại approved/form bản cuối: không overflow, bottom bar cố định/tabCộngđồng, nút Gửi phía trên bar/safearea, không còn snackbar report trong ảnh form. Ảnh portrait trong test là asset minh họa, không dữ liệu địa phương thực.
- flutter build apk --debug --dart-define=API_BASE_URL=http://10.0.2.2:5289 thành công exit0, APK ứng dụng chính tại build/app/outputs/flutter-apk/app-debug.apk (không phải APK integration). Không build iOS trên Windows.
- Feed backend hiện rỗng nên chưa xác minh populated detail/media/comments hoặc POST/report bằng tài khoản thật. Sửa/xóa bài/bình luận, màn Sông ngòi đầy đủ chưa thuộc bước này.
- API: GET posts/{id},areas,posts/{id}/media/{mediaId},posts/{id}/comments,me/comments,me/comments/{id}; POST posts/{id}/comments,content-reports. README/docs/architecture.md/docs/stitch-post-details.md cập nhật; backup build/source-backups/detail-20261128-150607. Chờ người dùng chọn bước tiếp, không tự mở rộng.


## Sông ngòi — đang triển khai
- Người dùng đồng ý bước màn Sông ngòi. Đọc PROGRESS/source/git status/log/AGENTS, Stitch Sông ngòi DOM/CSS/screenshot trước sửa. Backend vẫn giữ Swagger changes từ trước; không đổi backend.
- Phạm vi danh sách: tìm trạm/lọc hệ thống/nhóm lưu vực/trạng thái model thật và route thông tin trạm cơ bản. Full Chi tiết trạm (biểu đồ lịch sử/lưu trạm), AI/replay là bước riêng tiếp theo, chưa coi đã hoàn thành.
- API thật:basins200 Văn Úc;2trạm Hòn Dấu/Trung Trang;metrics unit=null;models Trung Trang có3horizon1/3/6, Hòn Dấu[]. Không có branch/quan hệ station-branch nên không dựng filternhánh/metadata giả. Nhãn cómodel không bảo đảm forecastmọithờiđiểm.
- Giữ client/config/session/MVVM/shell, backup build/source-backups/rivers-20261128-154035. Đang viết/test, chưa xác nhận analyze/UI/build.


## Sông ngòi — mốc kiểm thử source
- Danh sách đã triển khai theo Stitch: header/search/filter hệ thống/group, caption hỗ trợ từ models, loading/empty/error/retry độc lập. Route Thông tin trạm cơ bản dùng metrics/models riêng, unitnull không gán m; shell tab3 tự tải lần đầu, giữ filter/query/Back. Không thực hiện follow/write.
- Analyze sạch.14 unit/widget mới qua; regression114/114 qua (6live skip mặc định), explicit live suite6/6 qua với basins/stations/metrics/models thật. Test chữ2x3size và keyboard inset220 qua.
- Android integration đã chạy backend thật và các fixture; đang xử lý đồng bộ kiểm tra màn thông tin fixture, chưa chốt pass/ảnh/APK. Copy caption vừa đổi sang ngôn ngữ người dùng (hỗ trợ dự báo, khoảng giờ) thay cho chi tiết registry/modelversion.
- Tài liệu docs/stitch-rivers.md, README và architecture đã cập nhật. Full station chart/follow/AI/replay ngoài bước danh sách; filterbranch thiếu contract chính xác.


## Sông ngòi — hoàn thành bước danh sách
- Hoàn thành phạm vi đã thông báo: tìm trạm không dấu (tên/mã/hệ thống), lọc hệ thống cuộn ngang, nhóm trạm từ catalog thật, hỗ trợ dự báo riêng từng stationId, trạng thái loading/empty/partial-error/retry. Chọn/xem không tự follow hoặc gửi token. Route Thông tin trạm cơ bản đọc metadata/metrics/unit/horizon hỗ trợ, giữ bottom bar tab3 và Back/query/filter.
- Đọc Stitch DOM/CSS và screenshot Sông ngòi, dùng theme/font/icon local + RiverHeader/RiverStationTile. Không khởi tạo lại hoặc sửa backend/client/config/session. API thiếu branch/station-branch nên bỏ filter/subtitle nhánh; không thêm hệ thống/trạm từ mẫu. Unitnull ghi rõ chưa cung cấp, không bịa số đo hiện tại/cảnh báo.
- Backend thật: basins Văn Úc; Hòn Dấu và Trung Trang; metrics unitnull. Models Trung Trang hỗ trợ1/3/6giờ, Hòn Dấu[]. Caption dùng ngôn ngữ hỗ trợ dự báo, không đưa registry/version vào UX hoặc khẳng định có forecast ở mọi thời điểm.
- Format110file0đổi; flutter analyze sạch. Regression cuối115/115 unit/widget qua,6live skip mặc định.15test mới gồm readonly/auth/no-auto-follow/search/group failure/retry/race/dispose/unknown capability/refresh filter/404/Back/tab/layout2x320x640,390x844,768x1024 và keyboard inset220. Guard bổ sung bảo đảm refresh thất bại khi group chưa tải xong không báo kết quả rỗng sai.
- Explicit live suite6/6 qua: health/401/community/comments404/weather/hydrology; gồm parse basins/stations/metrics/models từngtrạm thực. Android integration_test/rivers_test.dart exit0/All tests passed: livecatalog/info + fixturemulti-basin/filter/search/empty/503group+models/retry/info/Back/tab; chỉ GET, không token hoặc ghi Supabase. Text entry bằng test adapter, chưa gõ bàn phím native thủ công.
- Đã xử lý lỗi TestAsyncUtils do expect trong MockClient callback khi pumpAndSettle: test ghi nhận request và assert sau thao tác, không đổi logic API/model vì lỗi của test. Bỏ toàn bộ log debug tạm. Sau integration bổ sung guard incomplete nói trên, kiểm tra bằng suite115.
- Driver xuất7 PNG hoàn chỉnh rivers-{catalog-live,info-live,partial-error-fixture,catalog-fixture,filter-fixture,empty-search-fixture,info-fixture} ở build/ui-check. Đã mở/xem7 ảnh đối chiếu Stitch; list có cuộn/chips ngang, text/icon đúng trạng thái, bottom navigation/safearea giữ tabSôngngòi. Fixture là dữ liệu test, không vào lib.
- flutter build apk --debug --dart-define=API_BASE_URL=http://10.0.2.2:5289 thành công exit0, APK ứng dụng chính build/app/outputs/flutter-apk/app-debug.apk. Không phải APK integration; chưa build iOS trên Windows.
- API GET basins,basins/{id}/stations,stations/{id}/metrics,stations/{id}/models. Không gọi observations/predict/follow ở bước danh sách. Full Chi tiết trạm (biểu đồ lịch sử/điểm chọn/lưu trạm), dự báo AI và replay chưa triển khai; không đánh dấu hoàn thành.
- README/docs/architecture.md/docs/stitch-rivers.md cập nhật; backup build/source-backups/rivers-20261128-154035. Giữ thay đổi Swagger backend từ trước. Chờ người dùng chọn bước Chi tiết trạm; không tự mở rộng.


## Chi tiết trạm và biểu đồ lịch sử — hoàn thành
- Người dùng đồng ý bước này. Đọc AGENTS/PROGRESS/source/git status/log và Stitch Chi tiết trạm DOM/CSS/ảnh trước sửa. Giữ frontend hiện có/MVVM/client/config/session/shell; không sửa source backend hoặc bí mật.
- Nâng StationInfoView: metadata lịch sử, chọn metric thật (ưu tiên water_level khi có), ngày kết thúc/7-14-30ngày, valueRaw/pointselection bằng tap hoặc nút trước/sau, chart CustomPainter, nguồn mở rộng, paging và retry. Đổi scope xóa điểm cũ ngay; revision/dispose guards và kiểm tra response scope/order/range/finite/timeBasis chống dữ liệu sai phiên query. Lỗi trang sau giữ phần đã tải; chưa tải hết ghi rõ, không gán thành missing.
- sourceClock giữ floating clock bằng UTC container để tính khoảng, không đổi giờ nguồn qua điện thoại. Quality theo ObservationQuality thực: SOURCE_UNVERIFIED/VALID/SUSPECT/INVALID, không bịa MEASURED/ESTIMATED. Chỉ nối điểm cùng nguồn/quality phù hợp, cách đúng1giờ; quy tắc hiển thị được ghi trên UI, không suy ra cadence API. Gap để trống, không nội suy/zero-fill. Trục tung rút gọn để đọc; thẻ điểm giữ raw riêng, giá trị rất nhỏ không thành0 do định dạng.
- Nút lưu trạm: guest invitation, đọc trạng thái riêng trước thao tác, PUT/DELETE tuần tự, bỏ lưu có xác nhận/tên trạm. Owner/generation/dispose và confirmation guard; outcome chưa rõ không báo thành công/retry mù quáng, phải GET kiểm tra. Chọn/xem không tự lưu hoặc bật push.
- API GET stations/{id}/metrics,stations/{id}/models,stations/{id}/observations?metric/from/to/page/pageSize1000; GET/PUT/DELETE me/followed-stations (PUT/DELETE có/{id}). from inclusive,to exclusive, source-local ISO không offset. Không gọi predict/replay.
- API thật hiện unitnull,SOURCE_LOCAL_UNVERIFIED,SOURCE_UNVERIFIED; không gán m hoặc số2,85 từ Stitch. Không có coverage/cadence/unitverification/branch contract: date picker cho chọn ngày, mặc định lịch thiết bị có thể empty; không giả định ngày có dữ liệu. Cửa sổ08–14/10/2021 đã xác minh thực tế nhưng chỉ trong docs/test, không hardcode thành mặc định app.
- Format cuối118file0đổi, analyze sạch.20 test mới và regression cuối135/135 qua,7live skip mặc định; explicit live suite7/7 qua gồm quan trắc/provenance thật và2099 empty. Tests source clock/quality/gap/race/paging/404/clear/saveunknown/owner/doublesubmit/date/point/source/guest; chữ2x320x640,390x844,768x1024 qua. Test locale vi khai báo supportedLocales như app; date picker đã xác nhận đóng, không cảnh báo hittest.
- Android integration_test/station_history_test.dart bản cuối exit0/All tests passed trên FloodAI_UI emulator-5556: live Hòn Dấu default28/11/2026 empty, guest, chọn14/10/2021 có168điểm thật, point/source/Back; fixture142điểm có26hgap/4quality,503 khi đổi14ngày xóa điểm cũ/retry, savePUT/bỏsaveDELETE204 đúngtarget. Text entry dùng Flutter adapter; không gõ native thủ công, không tạo tài khoản hoặc ghi Supabase thật.
- Driver xuất7PNG hoàn chỉnh station-{empty-live,guest-live,chart-live,source-live,quality-fixture,error-fixture,saved-fixture} ở build/ui-check. Đã mở/xem đủ7 so Stitch; sửa trục tung ellipsis và xem lại chart-live/quality-fixture bản cuối. Bottom bar/safearea giữ Sông ngòi, Flutter widgets/chart thật, không screenshot/WebView thay UI.
- flutter build apk --debug --dart-define=API_BASE_URL=http://10.0.2.2:5289 thành công exit0; APK ứng dụng chính build/app/outputs/flutter-apk/app-debug.apk, không phải APK integration. iOS chưa build trên Windows.
- README/docs/architecture.md/docs/stitch-station-history.md cập nhật. Backup build/source-backups/station-20261128-160108. Backend giữ Swagger changes từ trước; không migration/ghi dữ liệu thật.
- Chưa làm Dự báo AI/Phát lại lịch sử/màn Trạm đã lưu đầy đủ hoặc tự quay lại station sau đăng nhập. Chờ người dùng chọn bước tiếp theo, không tự mở rộng.


## Dự báo lịch sử — frontend hoàn thành, live200 còn phụ thuộc worker
- Người dùng đồng ý bước Dự báo. Đọc AGENTS/PROGRESS/source/git status/log và Stitch Dự báo mực nước DOM/CSS/screenshot trước sửa. Giữ backend/client/config/session/MVVM/shell; backup build/source-backups/forecast-20261128-162705.
- Route từ StationInfoView khi API models có hỗ trợ, truyền station/basin/giờ điểm chọn nếu đúng đầu giờ. HistoricalForecastViewModel quản lý model/issue/runningIssue/result/ref/scope, explicit serialized POST, bỏ response cũ khi đổi giờ, không tự chạy giờ mới hoặc retry. Giữ cùng giờ không xóa result. Repository chỉ sửa validation floating-clock bằng UTC container để tránh DST thiết bị; không thay API client/config/session.
- ForecastResults/ForecastChart tách component, mobilecards xếp dọc để đọc raw/timestamps, tablet đủ chỗ3cột. Xác nhận scope station/issue/version/horizons/targets/hash/finite/thresholdstatus. Result/horizon/nullableobserved/quality/unit/timebasis/threshold/source/hash lấy đúngresponse; không bịa m/cm, số liệu mẫu hoặc báo động chính thức. Mỗi POST thành công tạo run mới theo backend; nút chạy lại ghi lượt mới, outcome không rõ được giải thích, không autoretry.
- Ref GET water_level issue−47h tới issue+1giây (to exclusive), không nhận point sauissue, lọc đúng source và bỏ SUSPECT/INVALID. Chart chỉ vẽ12h tham chiếu cuối, ghi rõ không phải toàn bộ ba chuỗi đầu vào. Nét/giờ gốc phân chia với dự báo, comparison target markers riêng từ nullable observed; toggle/horizon/reference retry chỉ state/GET, không POST hoặc gửi future data.
- API GET stations/{id}/models;POST forecasts/historical body chỉ stationId/issueTimeLocal;GET stations/{id}/observations reference. Backend Văn Úc2021–2022 cần48h ba chuỗi và1/3/6h, unit/timebasis chưa xác minh. Không dùng ngày2024/số138141145 từ Stitch trong app; chúng chỉ ở fixture test. Phát lại chưa làm nên không dựng nút route rỗng.
- Format126file0đổi/analyze sạch;24 test mới và regression159/159 qua,9live skip mặc định. Test forecast live validation422 qua, success200 opt-in skip (không coi503 là200pass). Unit/widget cover race/serialize/body/ref cutoff/nullable/retry/models empty/error/invalid response/422503429404/controls/source và chữ2x320x640,390x844,768x1024.
- Backend thật đã thử2026 và2099->422;2022-10-15T12:00:00->503. Android integration_test/historical_forecast_test.dart exit0/All tests passed trên emulator-5556, liveForecastStatus503 và422 thật; fixture success/results/datechange/compare/reference503/GETretry/Back/tab3 qua. Không tạo tài khoản/nội dung người dùng hoặc forecast200 thật.
- Driver xuất8PNG hoàn chỉnh forecast-{unavailable-live,insufficient-live,controls-fixture,results-fixture,chart-fixture,source-fixture,error-fixture,reference-error-fixture}. Đã mở/xem đủ8 so Stitch; bbar/safearea/tabSôngngòi đúng, chart Flutter thật. Native text entry qua adapter, không gõ bàn phím native thủ công.
- flutter build apk --debug --dart-define=API_BASE_URL=http://10.0.2.2:5289 thành công exit0. APK ứng dụng chính build/app/outputs/flutter-apk/app-debug.apk, không phải APK integration. iOS chưa build trên Windows.
- README/docs/architecture.md/docs/stitch-historical-forecast.md cập nhật. Không source fixture/MockClient/debuglog trong lib. Backend chỉ giữ Swagger changes có sẵn, không migration/đổi bí mật/đăng ký lại model.
- Chưa xác nhận200 thật: worker8091 không chạy; không tìm thấy ml/runs/van_uc_trung_trang/backtest-2022-h2/manifest.json,3ubj hoặc forecast_data.py trong DACN2, FLOODAI_ML_DIR chưa đặt, Python hiện thiếuxgboost. Đã hỏi đường dẫn bundle qua async, chưa có câu trả lời. Không lấy model LarNO/Đà Nẵng thay thế/train model mới/ghi hash khác để lấp kết quả.
- Việc tiếp theo trong bước này: nhận đúng thư mục ml, khởi động inference theo README backend và xác nhận một forecast200 thật (POST sẽ tạo1run). Không tự mở rộng sang Replay hoặc màn mới khi phần live đang cần tài nguyên này.

## Emulator Pixel 9 mới 12 GB — hoàn thành (2026-11-28)
- Người dùng chọn tạo máy mới và giữ Pixel_9 cũ sau lỗi cài APK thiếu bộ nhớ. Tạo AVD Pixel_9_FloodAI, tên hiển thị Pixel 9 FloodAI 12GB, Android 16 API 36 x86_64; data partition 12 GB. Máy cũ đã tắt, không wipe hoặc xóa ứng dụng/tài khoản; APK tạm cũ đã sao lưu trước khi dọn.
- Máy mới hiện là emulator-5556; flutter run --no-resident với API_BASE_URL=http://10.0.2.2:5289 build/cài/chạy thành công. Xác nhận pid 4224 và topResumedActivity vn.edu.floodai.flood_ai/.MainActivity; /data 12G, dùng 1.6G, còn 10G. Không kiểm tra trực quan ở bước này.
- Không sửa source ứng dụng/backend. Chạy lại: flutter emulators --launch Pixel_9_FloodAI rồi flutter run -d <device-id> --dart-define=API_BASE_URL=http://10.0.2.2:5289. Device ID có thể đổi sau lần mở máy khác.

## Nền Main thời tiết chuyển động — đang kiểm chứng (2026-11-28)
- Người dùng yêu cầu cảnh ảnh/video chân thực theo WMO/ngàyđêm, giữlayout/API/shell. Đọc source/progress/gitbackend và ảnh user. Backup build/source-backups/weather-background-20261128-221937, đổi đuôi .bak để không bị analyzer coi là project con.
- Đã lấy15clip Pexels theo URLfile quan sát trực tiếp trên trang nguồn, license cho phép dùngapp; encode H264 baseline540x960/24fps/mute, blend1s vòng lặp7s, ảnhposter từclip. Tổngvideo9,646,843bytes. Đã xem contact sheet15poster; overcast dùngclipmâyxám storm_day, không dùngclipovercast_day sáng; storm dùngheavy rain và khôngchớp. Clear-night dùngảnhUnsplash cósẵn vìcliptrăngcómây khônghợp trờiquang.
- weatherScene phân biệt20scene/rainintensity/ngàyđêm; APIisDay ưu tiên, fallbackvalidAt đúngtimezone06-18h xấp xỉ, zonekhôngbiết->neutral; snowunsupported->neutral. Main keyareaID ngănposterđịa phươngcũ; VMrequestguardgiữnguyên. Video serialglobaloneowner, lifecycle/route/TickerMode/viewport/reducemotion/decodererror/disposal; areathumbnailstatic. Overlaygiảmopacityso trước, fonts/layoutkhôngđổi.
-10test mới qua; regression169/169 qua,9live skipmặcđịnh; analyze sạch. Đang chạy Android integration dùngbackendthật choĐàNẵng/chuyểntab, vàfixtureweathercodeschỉtrongtest đểkiểmtra decoder/cảnhdaynight/screenshots. Chưa chốt visual/buildAPK cuối; không sửa backend.

## Nền Main thời tiết ảnh/video — hoàn thành (28/11/2026)
- Đã chạy native Android integration trên Pixel_9_FloodAI (emulator-5554, API36): exit0/All tests passed. Chọn Đà Nẵng từ backend thật và chuyển tab dừng/phát lại;15kịch bảnWMO day/night dùngfixture chỉtrongtest, nativeVideoPlayer volume0/isLooping/isPlaying/positiontiếntriển qua; giảmchuyểnđộng khôngtạoVideoPlayer. Xuất17PNG trong build/ui-check/weather-background*.png.
- Đã xem trực quan screenshot nắng/mây/âm u/mưa lớn/mưa phùn ngày+đêm/sương/ngàyquangđêm/nightovercast/heavynight vàliveĐàNẵng. Chữ/thẻ/bottomnav đọc rõ, ảnh kết thúc ở vùnggiờ vàphíadưới nền sáng; không tự nhận đã kiểm tra trênthiếtbịiOS/máythật. Cảnhclear-night vẫnảnh tĩnh theo nguồnUnsplash cũ; giông dùngcảnhmưa dày, khôngchớp.
-169unit/widget test qua (10mới),9live skipmặcđịnh; analyze cuối sạch, formatqua.15MP4 đượcffmpegdecodekiểmtra +ffprobe, manifestSHA256/nguồn/license đãlưu; APKchínhđã kiểmtraZIP thực có15video9,646,843bytes+15poster, khôngplaceholder.
- flutter run --no-resident ứngdụngchính thànhcông: build/cài/chạy trênemulator5554, pid4773 vàtopResumedActivityMainActivity xácnhận. Log build/weather-background-main-run.log; APK build/app/outputs/flutter-apk/app-debug.apk (200,939,975bytes). Không để APKintegration thaybảnứngdụngcuối.
- README/docs/weather-background.md/assets/weather/SOURCES.md/MEDIA_MANIFEST.json cậpnhật. Backend/API client/session/request-order giữ nguyên; chỉ phát triển frontend. Không ghi dữliệu/tàikhoản thật trongtest. Các APIđọc thật vẫnGETareas/current/forecast. Đã hoàn thànhphạmvi; chờphản hồi ngườidùngtrướckhimởrộng.


## Nền bầu trời v2 — đang chờ nguồn ảnh đúng kích thước (28/11/2026)
- Người dùng chốt sky-only,6buổi,WMO,ảnh độc lập native>=1080x1920. Đã đọc hướng dẫn/source/docs và xác minh contract không có sunrise/sunset; repo Git theo AGENTS không tồn tại, dùng repo hiện tại.
- Built-in imagegen tạo riêng2ảnh sáng, đều native941x1672 (ffprobe), chưa đạt minimum. Đã hiển thị xem trước, lưu docs/design-drafts/sky-v2, chưa bundle hoặc đổi nền đang chạy. Không upscale/cắtcollage.
- Thêm weather_period.dart +4test qua, format và flutter analyze sạch. APIisDay ưu tiên; validAt+timezone và6mốc giờ cấu hình, zone không biết không dùng giờ thiết bị. Resolver mới chưa tích hợp media chờasset; giữ nguyên backend/API/layout/race/lifecycle.
- Bộ60prompt độc lập trong docs/design-drafts/sky-v2/sky-prompts.json chỉ là kế hoạch, chưa tạo đủ60ảnh. Đang hỏi user chọn CLI Image API (cầnOPENAI_API_KEY cấu hìnhlocal, không gửichat) hoặc cung cấp ảnh đủsize. Chưa có câu trả lời; không tự chuyểnCLI. Chưa chụp Main bộnềnmới, chưa đạt nghiệmthu.
- Tiếp theo: nguồn ảnh đủsize -> xem từngasset -> mapWMO+period -> tích hợp vàtest/analyze/native screenshots7case. Không mởrộngbackend.

## Bộ nền bầu trời v2 — đã thay ảnh, đang xác minh cuối
- Đã tích hợp60PNG riêng (10nhóm x6buổi) vào Main/thẻkhuvực; catalogstatickhông mởvideo. Ảnh tạo bằng built-in imagegen; prompt/corrections/gallery và SHA256/native kích thướcđãlưu. Fog6ảnh tạo lại vì lầnđầu quátrong.
- Tấtcảảnh941x1672, đã thôngbáo user khôngđạtminimum1080x1920; khôngupscale. Chưa coi đạtnghiệmthu độphângiải. Giữ API/VMrequestguard/theme/bốtục/shell, overlaygiảmđộche. Analyze sạch; regression đangchạy, chưa chụpMainmới.

## Bộ nền bầu trời v2 — đã tích hợp và kiểm tra (28/11/2026)
- Thay nền Main/thẻkhuvực bằng60PNGsky-only riêng (10nhóm x6buổi) tại assets/weather/sky_v2,97.8MB trước2chỉnhcuối. Built-inimagegen; khôngcắtcollage/upscale. Fog6ảnh vàclearnoon/night2ảnh tạo lại để đúngsương/tránhicon. Gallery/prompt/corrections/manifestSHA256 được lưu.
- Chọn bằngWMO + validAt/timeZone + APIisDayưu tiên;6mốc giờcấu hình. Backend khôngcósunrise/sunset nên khôngbịa. Mainperiod/catalogstatic khôngmởdecoder; lifecyclecũvẫn giữ, API/session/VMrequestguard/layout/font/bottomnavkhôngđổi.
-176unit/widget qua,9liveopt-in skipmặcđịnh; sau2ảnhcuối+nhãnAI17targetedqua, analyze sạch. Nativeintegration2lầnexit0 trênPixel_9_FloodAI5554: liveĐàNẵngpicker/tab +20fixtureconditions/periods+reducedmotion,22PNG trongbuild/ui-check. Đãxem7trườnghợpbắtbuộc vàlive/fog; đãxemlại noon/night sauchỉnhicon. KhôngcoifixturelàAPI thật.
- Giới hạn còn nguyên: tấtcảảnhgốc941x1672, chưađạtminimum1080x1920/ưu tiên1440x2560; đãthôngbáouser. Khôngtuyênbốđạtnghiệmthuđộphângiải hoặcđãreviewtrựcquantấtcả60ảnh. Chưa kiểmtra iOS/máythật.
- Đang cài/chạy lại entrypointmain sauintegration; bước này chỉthayfrontend vàdocsprogress, khôngsửabackend/codeAPI hoặcghiDB.


- Bản main cuối đã flutter run --no-resident thành công, emulator5554 PID5227; không để APKintegration thaybảnứngdụngchính. Log build/sky-v2-main-run.log.


## Animation bầu trời — đang kiểm tra native
- User đồng ý thêm animation trên bộảnhhiệncó. Thêm SkyWeatherMotion: pan rấtchậm toàncảnhmây/sương; vệtmưa gradient cóđộsâu vàmậtđộ28/64/112/128 theoWMO. Khôngdùngchấmhạt, khôngvideo/thêmasset/backend, khôngchớpgiông.
- Tái sử dụng gateanimate/reducedmotion/route/tab/lifecycle/viewport; staticclear/neutral/night vàthẻkhuvực khôngchạy. Chỉrepaintnền, nội dung/UIgiữnguyên. TestlayoutMainbậtreducedmotionđểpumpAndSettlekhôngchờloopvôhạn.
-3testmotionmớiqua;179regressionqua,9liveopt-in skipmặcđịnh; analyze sạch. Nativeintegrationđãbổsungassertclocktiến/tabpause/resume/rain+cloudframepair/reducedmotionheavy; chưachạynativebảnmới.


## Animation mây/mưa — hoàn thành (28/11/2026)
- SkyWeatherMotion pan toànảnhmây/sương chậm; Canvas vệtmưa theoWMO/intensity, khôngphải video, khôngchấmhạt, khôngtáchcloudmaskđộc lập. Chỉđộngnền; giữảnh/dayperiod/API/VM/layout/font/shell. Clear/neutralgiữtĩnh, khôngchớpgiông.
-179testqua,9liveopt-in skipmặcđịnh; analyze sạch.3testmớiqua: cườngđộ vàpause/resume tab/route/lifecycle/reducedmotion. TestlayoutMain bậtgiảmchuyểnđộng để khôngchờrepeat.
- NativePixel_9_FloodAI5554 integrationexit0/Alltestspassed: liveĐàNẵngWMO/API, kiểmtraclockmotiontiến, tabpause/resume,20fixtureconditions/periods, giảmchuyểnđộngheavy.24PNGxuất (2framepair rain/cloud), đãxemraindaypair/cloudy. KhôngtạoDBuser/sampletronglib.
- ClipQA screenrecord build/ui-check/sky-animation-check.mp4 ~47.7s1080x2424; đãxemkhungmẫu, khôngcoilàbenchmarkFPS hoặc đãxemtoànbộvideo. Log build/sky-animation-integration.log.
- Giữgiớihạnảnhnative941x1672; khôngthêmvideoasset hoặc tuyênbốđạtsizecao/mâytáchtừnglớp. Chưatest iOS/máythật. Đangchạylạimainthực sauintegration.


- Chốt chạy main thực thành công sau integration, emulator5554 PID4844; APK build/cài/run exit0, log build/sky-animation-main-run.log (qua nửađêm29/11/2026). Không để bản fixture chạy cuối.


## Release trên Samsung A22 qua tunnel — 29/11/2026
- Buildrelease13.7s/APK163.0MB với API_BASE_URL=https://api.lengoquocbo.me; adbinstall-rSuccess vàamstartStatusok trênSM-A225Farm64,PID15146. Khôngsửasource/configmặcđịnh hoặcxóadữliệu.
- Đãxemscreenshotbuild/ui-check/a22-tunnel-release.png: Maindaily/sourcecódựbáoOpenMeteocậpnhật15:24. ChưakiểmtrahếtUI/animation trênmáythật; chưa tíchhợpGloFASvàomobile.
- Publichealth/areas200lượtđầu; DNS8.8.8.8cóIPCFnhưng1.1.1.1cònNXDOMAIN. HTTPScurl--resolveđúnghostTLSđếnIPCFxácnhậnweathercurrent/forecastarea4vàflow-forecastsnong_sonđều200. Khôngbỏcertificateverify. NếuđổimạngcóthểcònđợiDNSđồngbộ.


## Tương thích backend GloFAS — đang triển khai (29/11/2026)
- User chọn sửa Flutter trước. Backup lib/test/integration/docs/PROGRESS: C:\Users\ADMIN\AppData\Local\Temp\FloodAI-Flutter-before-GloFAS-20261129-161114
- Thay luồng Văn Úc legacy bằng module flow MVVM: danh mục/lọc khu vực, điểm dự báo, lưu lượng theo ngày UTC, nguồn/chất lượng/stale, follow BASIN/FORECAST_LOCATION dùng session hiện có. Giữ shell/theme/API client. Bổ sung weather isStale và reason resolve report.
- Code và tests legacy đã lưu backup rồi thay thế; đang bổ sung tests contract/race/session/UI và chạy analyze/regression. Chưa sửa backend/admin hoặc DB.

- Mốc kiểm tra: analyze sạch; 129 regression qua/6 live opt-in skip trước bổ sung chart. Test GloFAS thật trên backend kiểm thử 5291 qua (8 daily), Weather current area4 HTTP200/isStale false. A22 unauthorized; user chọn kiểm tra bằng test, để điện thoại sau. Có screenshot widget chữ1.6x, không phải ảnh máy thật. Đang chốt chart/ảnh/test cuối và build APK.
- Hoàn tất Flutter tương thích168f87c: module flow MVVM thay luồng legacy; danh mục/lọc khu vực, capability ACTIVE, chi tiết summary/chart/daily m³/s theo ngàyUTC, nguồn/fetchedAt/quality/stale; follow BASIN/FORECAST_LOCATION bảo vệ session/race. Chọn xem không tự follow. Weather isStale, resolve reason bắt buộc.
- Analyze cuối sạch. Full regression129qua/6liveopt-in skip; 10testmodule qua sau sửaUTCchart. LiveFlow bằng DartHTTP trên backend168f87c chạy riêng5291qua, 8daily; Weatherarea4HTTP200. Không ghiDB hoặc chạy migration; serverkiểmthử5291đãdừng.
- Đãxem ảnh widget fixture chữ1.6x, cuộn đếnnguồn/bottomnav, unsupported và503/retry qua. Ảnh build/ui-check/glofas-*.png không phải máy thật; font mặcđịnh của một số control trong widgettest có khác render native. User chọn đểA22sau; chưa test native hoặc authenticated follow với tài khoản thật.
- APKrelease cuối build thànhcông54.8s/162.3MB: build/app/outputs/flutter-apk/app-release.apk, API_BASE_URL=https://api.lengoquocbo.me. Build đầu vướng pluginregistrant integration_test khi chạy Fluttertest song song; buildtuầntựđãqua, khôngthêmpluginvàodependencies. KhôngcàiA22/xóadữliệu. Backend/adminsourcekhôngsửa.
- Code/testlegacy đãbackup TEMP FloodAI-Flutter-before-GloFAS-20261129-161114; docs/glofas-mobile.md làcontract hiện tại, docslegacyđánh dấu lưutrữ. Chưa thêmUI moderator khu vực/quản trị vào mobile. Bước tiếp tùyuser: chạy backendbảnmới/càikiểmthửA22 hoặc sửawebadmin; khôngtựmởrộng.
- User yêu cầu build lại APK (29/11/2026): flutter build apk --release --dart-define=API_BASE_URL=https://api.lengoquocbo.me thành công, assembleRelease7.0s,162.3MB. APK build/app/outputs/flutter-apk/app-release.apk. Không sửa source hoặc cài A22; lần kiểm tra USB gần nhất vẫn unauthorized.

## A22 đã kết nối server qua domain (29/11/2026)
- Tìm thấy app user cài debug (kernel_blob,application-debuggable), origin10.0.2.2:5289, khôngcódomain; khácAPKrelease. Backend/tunnel/API200; điệnthoạiDNSIPv4/IPv6đượ c, khôngđổiDNS.
- Càiđèrelease bằngadbinstall-rSuccess, giữdữliệu; nativeA22đãtảiđượcdanhsáchtỉnhvàthờitiếtĐàNẵng24°Cmưaphùn,valid17:45/cậpnhật17:54. Khônggiảlập/kêtdữliệumẫu. Khôngsửacodehoặcfollow.
- Chạymáythậtbằngflutterrunphảitruyền--dart-define=API_BASE_URL=https://api.lengoquocbo.me. ChưakiểmtraGloFASdetail/followauthenticated trênA22. Ảnhchẩnđoánkhôngđưararesponsevìcóoverlaycánhân.


## Chọn địa phương theo vị trí — đang triển khai (29/11/2026)
- User đồng ý chiaFlutterGPS/backendpolygon. Backup C:\Users\ADMIN\AppData\Local\Temp\FloodAI-before-location-20261129-182447
- Đãthêm nguồnGPSforeground1lần, lưu chếđộ/manualcode riêngkhônglưuGPS, restore/resumeauto khôngtựxinquyền, chọnmanualhủyresponseGPStrễ; controlsMainvàresolverRepository. Đangchạydependencies/analyze/tests; backendendpointđangkiểmtra.
- Hoàn tất source: analyze sạch, full140testqua/7liveopt-inskip,11locationtestbao gồmrace/persistence/permission/manual/chữ1.6xqua. LiveDartresolveđiểmthamchiếuĐàNẵngqua backend5291MATCHEDda_nang. Backend50testqua; invalidHTTPNaN/Infinity/quábiên/thiếufield400,ngoàivùng200OUTSIDE,ĐàNẵng/TamKỳ200MATCHED.
- APKreleaseđịnhvịbuildthànhcông162.8s/162.6MB, API_BASE_URL=https://api.lengoquocbo.me; build/location-release-build.log có lỗi Kotlinincremental khácổC/D nhưngcompilerfallbackđãhoànthành/exit0. KhôngsửaGradle hoặc nângAGP; pingeolocator_android5.0.2đểgiữAGP8.
- Chỉxincoarse/fineforeground saukhingườidùngbấmDùngvịtrí,khôngbackgroundpermission/stream; tựđộnglầnmởsaucheckquyềnđãcấp. KhônglưuGPS; chỉmode/manualareaCode. ChọnmanualkhôngbịGPSresponsecũghiđè;khôngauto-follow.
- Chưa cài APK địnhvị/A22 hoặc cấp quyền GPS thật, chưa testiOS. Server5289/tunnelngườidùngchưarestart nên chưa cóendpointmới; serverkiểmthử5291dừngsauQA. Cần bước triểnkhai runtime/càiAPK vàuserchoquyềnđểtestnative. Hướngdẫndocs/weather-location.md; backupTEMP FloodAI-before-location-20261129-182447.

## A22 xác nhận dùng được định vị — 29/11/2026
- Nguyênnhânserverđangchạybảncũ,resolve-location404local/domain. Đãrestartbackendsource mới, kiểmtra200/MATCHEDda_nangcảhaiURL; khôngsửaFlutter/DB/tunneltronglầnsửanày.
- USBADBchưanhậnA22; khôngcàiđèhoặccấpquyềnthayuser. Saukhisửaserver,userthửlạivàxácnhậnĐịnhvịđãhoạtđộng. Đây làxácnhậnnativetừuser, khôngphảilogGPSdoagentđọc. Backend5289đượ cgiữchạy.

## Sông ngòi: tóm tắt → biểu đồ → chi tiết ngày — đang kiểm tra (29/11/2026)
- Theo đề xuất user, sửa module flow hiện có, giữ MVVM/API/session/shell; backup TEMP FloodAI-before-flow-chart-20261129-195729. Runtime5289 xác minh NôngSơn có summary/trend/flowRiskReference/daily exceededThreshold thật; không sửa backend/DB.
- Thêm chartchọnđiểm/chipngày, highlightđỉnh, nhãnvượtP90/P95/P99, toggleđườngngưỡng+giảithíchphânvị; thẻngàyvàexpandtừngngày. Thêm modelreference/exceededThreshold, UTCweekday/trend, thôngtinđiểm/lưuvực/cậpnhật trướcsummary, stale/422/503 rõràng. Đang chạy testschữlớn/zero/missingreference/toggles vàkiểmtraảnhfixture; chưabuild/càiAPK.
- Kiểm tra source cuối: flutter analyze sạch; full143passed/7liveopt-inskip.13module/chart tests qua, gồm tap/chip/thresholdtoggle/zero/missingreference/stale/chữ1.6x, shellbottomnav, HTTP422/503retry. Đã xem ảnhfixture summary/chart/day/thresholds, phát hiện và sửa vùngCustomPaint thiếuwidth; chart8mốc hiểnthị đủ trên430px, màn nhỏ cuộnngang. Nguồn/tênlưuvực lấyAPIregistry.
- Live DartHTTP test trên backend5289 qua: registryvà8daily parse thật; không ghiDB hoặc đổi backend/tunnel/admin. Đang buildAPKrelease domainapi.lengoquocbo.me; chưa cài/chạymànmới trênA22.
- Chốt hoàn tất: sau chỉnh nhãn đỉnh tránh chồng đườngngưỡng,3charttests cuốiqua và analyze sạch(13.6s). Full143passed/7skip trước sửa vịtrínhãn; liveFlow5289passed. Đãxemảnhcuối flow-thresholds-v2.png: đủ8mốcngày, ngưỡngtáchlabel, chữ1.6xkhôngoverflow. Ảnh vẫn làwidgetfixture, khôngphảiA22/live.
- ReleaseAPK cuối build108.0s thànhcông,170547528bytes/162.6MB tại build/app/outputs/flutter-apk/app-release.apk; API_BASE_URL=https://api.lengoquocbo.me. Chưa cài/chạyAPK nàytrênA22. UsernhắnTiếptụctronglúcbuild, giữphạmvihoànthiệnmànSôngngòi.
- Bước tiếp: user chọn cài/nghiệmthu trênA22. Không tự thay backend hoặc mởrộngwebadmin.

## Thiết kế Sông ngòi theo prompt ec1894b9 — đang kiểm tra 29/11/2026
- User gửi prompt ReactNative/Expo; chuyển sang Flutter hiện có, không khởi tạo lại/thêmframework. Backup TEMP FloodAI-before-river-redesign-20261129-230236. Thẻ ưu tiên gradient, thiếu mực nước gọn, charttôvùng, thanhgradient+con trỏ đối chiếu đủngưỡng, chipngàyngang, giải thích mởvàswitchmứcso sánh mặcđịnhtắt. KhônglộP90/P95/P99/mãđiểm/enum trênUI. fetchedAt cốđịnhUTC+7, ngày dựbáogiữnguyên.
- HeaderSôngngòi/chọnlưuvực+điểm/refresh, dùngregistrythật; commitđiểm mới tạoVMmới vàdisposecũ, tránhresponsechéo. Giữbottomnav/session/follow. Skeleton,422chọnđiểmkhác,503retry; giữdữliệustalekhithửcậpnhật. Dữliệuthiếulàgap,không0.
- 15module/charttestqua sau sửa skeleton90pxbịtràn thành112px. Đãxemảnhwidgetfixturepriority/chart/báođộngIIminhhọa. Componentwaterlevelchỉpresentation/previewcónhãnMinhhọa, khôngmapAPI/inventschema; backendhiệnnullwaterLevelM/officialAlertLevel nênmànthậtthiếudữliệu, khôngsuydiễntừlưulượng. Đangtestselector/race/ảnhcuối/analyze/fullregression, chưabuild/càiAPK.
- Mốc QA:17moduletests qua; analyze trước chạycuối sạch. Kiểmtraraceđổilưuvực/điểm+disposeVMvàstale503passed; đãxemảnhfixtureheader/bottomnavchữ1.6x/explanation/waterII. Đang fullregression/live5289/buildAPKcuối. Khôngsửabackend/DB hoặc càiA22.
- Chốt sourceQA: flutteranalyze sạch5.0s; full147passed/7liveopt-inskip;17module/charttestsqua; liveFlow5289passed8daily. Đãxemảnhwidgetfixturepriority/chart/selected/explanation/headerbottomnav1.6x vàwaterII; khôngclaimnative. Táchloadingfetch khỏimodalđangmở, snapshotstale giữkhi503, GlobalKeychartổnđịnh, chipđangchọn đượcrevealngang.
- ĐangbuildreleaseAPI_BASE_URL=https://api.lengoquocbo.me. Không đổi backend/admin/DB hoặc càiA22. Biếnthểbáođộng/quantrắc chỉpreview Minhhoạ, chưa nốiAPI vìthiếucontractngưỡng/trạm/hệca ođộ.
- Hoàn tấtAPKUI mới: flutterbuildapk--release domainapi.lengoquocbo.me thànhcông75.1s/163.2MB, build/app/outputs/flutter-apk/app-release.apk. Sourcecuốianalyzesạch,147regressionpass/7skip,17modulepass,live5289pass; khôngcàiA22. Ảnhwidgetfixture build/ui-check/river-priority.png,river-chart.png,river-selected-day.png,river-explanation.png,river-large-text.png; water-*.pngminhhọariêng. Backend/admin/tunnel giữnguyên, khôngghidữliệuthật.
- Phầnchờ: dữliệumựcnước/ngưỡngcùnghệca ođộ/cùngtrạmcónguồn chưađượ cAPIcungcấp, vìvậybáođộngchỉcócomponentpreview, khôngcoilàchứcnăngliveđãxong. ChờusernghiệmthuhoặcchọncàiA22.

## Bàn giao Git frontend — 30/11/2026
- User yêu cầu push code Flutter. Đối chiếu origin https://github.com/QuocHuy205/FloodAI.git, master và origin/master tại788fe6f trước xuất bản; fetch thành công, không có commit remote mới.
- Thay đổi bàn giao: UI Sông ngòi, tương tác biểu đồ/mức màu/chọn điểm, trạng thái stale/thiếu dữ liệu, component minh họa mực nước, tests và tài liệu. Giữ build/APK ngoài Git.
- Kiểm tra trước commit: git diff --check sạch; flutter analyze sạch;147 tests qua/7 live opt-in skip. Không sửa backend/admin hoặc DB trong bước này.

## Thay mực nước bằng mức cảnh báo lưu lượng — 30/11/2026
- User chốt bảng Q<P90/chạmP90/P95/P99 thành chưa chạm/Mức1/Mức2/Mức3, đặt ngay vịtrí thẻMựcnước&báođộng trướcchart. Backup TEMP FloodAI-before-flow-warning-20261130-100509; HEADtrướcsửa f20786a, khôngthaybackend/admin.
- Thêm FlowWarningAssessment tínhmứccaonhất/phầnvượt/%từngđiểm, dùngrawQ/ngưỡngAPIđểphânloại trướcformat. Đạt khiđúngngưỡng;thiếungưỡng/Q=>chưađủ,ngưỡng0khôngchia%,dướiđầuhiệnkhoảngcách. FlowWarningCard thayplaceholder; nângselectedDate lêncontent, chartcallback đồngbộthẻtrênngàychọn; summarytoànkỳgiữnguyên. Khônghardcode1000hoặcngưỡngNs/Tmtrongproduction.
-21moduletestsqua, gồmvídụ1000với2bộngưỡngkhácnhau,ranhgiới,0/missing/nonfinite,đồngbộchọnngày;đãxemảnhfixture river-flow-warning/selected. Backend5289đangtắt(connectionrefused),chưakiểmtralive;đốichiếureferenceconfiggóimodelthayvìbịa số. Đangchạyanalyze/fullregressioncuối.
- Chốt kiểm tra source: analyze sạch5.1s, full151passed/7liveopt-inskip,21modulepassed, gitdiff--check sạch. Đãxemảnhfixture thẻMức2/vượt2m³s(1.3%)vàngàychạmđúngngưỡng hiểnĐạt;thẻthayđúngplaceholder cũtrướ cchart. ĐangbuildAPKrelease; chưakiểmtraA22/livevìbackendlocalđangtắt. Chưacommit/pushlầnsửamới.
- ChốtAPK: buildrelease thànhcông96.1s/163.2MB tại build/app/outputs/flutter-apk/app-release.apk dùngapi.lengoquocbo.me.151testpass/analyzesạch;khôngcàiA22,khôngtestAPIlivevìbackendtắt. Chưa commit/pushthayđổimới. Chờuserchọnbướctiếp.
- 30/11/2026 bàn giao Git theo yêu cầu user: fetch origin/master không có commit mới; diff sạch. Phạm vi commit gồm thẻ cảnh báo lưu lượng, phép tính/ngày chọn, kiểm thử và tài liệu;151tests/analyze/buildrelease đã qua ở cùng source. Không đưaAPK/build hoặc backend/admin vào commit.
