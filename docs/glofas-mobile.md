# Flutter với backend 168f87c

Luồng Sông ngòi dùng danh mục river-basins, forecast-locations và areas/{areaCode}/hydrology.
Chọn điểm để GET flow-forecasts/{stationCode}. Không dùng API historical/metrics/observations/models đã bị xóa.
Lưu vực và điểm theo dõi dùng me/follows với BASIN hoặc FORECAST_LOCATION, định danh bằng code.
Các khu vực theo dõi hiện có vẫn dùng followed-areas, không chuyển ID khu vực sang ID trạm.

Màn chi tiết hiển thị lưu lượng m³/s theo ngày UTC, summary, chất lượng/stale, nguồn và thời gian lấy.
Không đổi lưu lượng thành mực nước hoặc cấp báo động. Điểm chưa active không gọi dự báo.
Chọn địa phương chỉ lọc tham chiếu địa lý; không tự follow, không kết luận tỉnh bị ngập.
Phiên thay đổi vô hiệu hóa request theo dõi đang chạy; đổi khu vực vô hiệu hóa response cũ.
Weather đọc isStale và báo dữ liệu cũ; dữ liệu thiếu không thay bằng 0.

Code/test của luồng Văn Úc cũ được sao lưu trong TEMP trước khi thay thế; test cũ không còn đại diện contract backend mới.

## Kiểm tra thực tế
- flutter analyze sạch; full suite 129 passed, 6 live opt-in skipped; module 10 passed sau chốt UTC chart.
- flutter test test/live_flow_test.dart --dart-define=RUN_LIVE_FLOW=true --dart-define=API_BASE_URL=http://127.0.0.1:5291: passed với backend168f87c và dữ liệu Open-Meteo thật.
- Widget test có chữ1.6x, bottom bar ở chi tiết, cuộn đến nguồn, unsupported,503,retry; ảnh trong build/ui-check/glofas-*.png là fixture, chưa xác minh render native. Một số font control widget test khác native.
- Release APK dùng https://api.lengoquocbo.me build thành công. Chưa cài A22 theo lựa chọn của user; follow ghi/đăng nhập thật và UI moderator chưa được kiểm tra/tích hợp tương ứng.

## Bố cục dự báo lưu lượng — 29/11/2026
- Tên điểm, tên lưu vực từ registry (fallback code) và fetchedAt nằm trước tóm tắt. Summary dùng peakDateUtc/peakDischargeM3s/trend/summaryMessage từ API; không tự kết luận ngập hoặc cấp báo động.
- FlowChart tương tác bằng chạm điểm hoặc chip ngày (hỗ trợ bàn phím/semantics), mặc định chọn ngày đỉnh từ summary. Trục X ngày UTC, Y m³/s bắt đầu0; đánh dấu đỉnh và dùng màu + nhãn tín hiệu/ngưỡng trong chip/thẻ. Ngưỡng bật làm trục Y tự bao gồm giá trị; ngày thiếu không tự thêm hoặc nội suy số liệu.
- Đọc flowRiskReference.p90M3s/p95M3s/p99M3s và dailyForecasts.exceededThreshold. FilterChip bật/tắt từng đường; thiếu/null/âm/không hữu hạn/thứ tự ngược không vẽ ngưỡng. Không thay thiếu bằng0. Không tự tính exceededThreshold trên frontend.
- Chi tiết ngày ngay dưới biểu đồ và danh sách mở rộng từng ngày. P90/P95/P99 có giải thích phân vị lịch sử ô lưới, không phải ngưỡng báo động chính thức.
- Dữ liệu cũ có nhãn;422 hiển thị Chưa hỗ trợ dự báo,503 Tạm thời chưa có dữ liệu và Thử lại. Giữ guard response/session và bottom navigation hiện có.
- Ảnh build/ui-check/flow-*-v2.png là widget fixture; không phải ảnh A22 hoặc số liệu live. Kết quả analyze/regression/live và APK ghi trong PROGRESS.md.

## Thiết kế mới theo prompt 29/11/2026
Thay phần giao diện của mô tả cũ ở trên: mức so sánh không còn hiện P90/P95/P99 hoặc mã enum trên UI. Trình bày Header → một thẻ ưu tiên → mực nước → biểu đồ tô vùng → thanh màu và ngày → chi tiết ngày → giải thích/nguồn. Chọn ngày không thay thông tin ưu tiên toàn kỳ.

- Header có chọn lưu vực/điểm từ registry và refresh. Đổi điểm dispose VM cũ, tạo VM mới; tên và response cũ không trộn. Chỉ xem không tự follow. Skeleton chỉ trong thời gian tải thật.
- Thanh mức lấy tín hiệu/exceededThreshold từ API; UNKNOWN hoặc thiếu discharge luôn chưa đủ thông tin. Con trỏ cần đủ ba mức đối chiếu hợp lệ, không dựng vị trí khi thiếu. Dải ngày ngang tự đưa ngày chọn vào vùng nhìn thấy. Mức so sánh nằm trong giải thích, mặc định tắt và ẩn đường thiếu.
- Chart ngắt đường/vùng tô khi discharge=null hoặc thiếu ngày lịch. Không đổi thiếu thành0, không thêm điểm theo giờ. fetchedAt hiển thị UTC+7 cố định; ngày dự báo không dịch ngày.
- Stale giữ số liệu và thời gian gốc, cho thử cập nhật lại; snapshot stale vẫn còn nếu retry thất bại.422 chọn điểm khác,503 thử lại; không fallback sang fixture.
- WaterLevelPresentation/FlowWaterPriority/FlowWaterLevelCard là component trình bày phục vụ các biến thể minh họa. Chúng chỉ nhận số liệu của một trạm/cùng hệ cao độ với ba ngưỡng có thứ tự; không có JSON/API mapping. Backend hiện waterLevelM/officialAlertLevel null, chưa có hợp đồng ngưỡng mực nước có nguồn/hệ cao độ, nên production chỉ dùng FlowWaterLevelCard(null). Không tự bật các ví dụ trong app, không suy báo động từ lưu lượng. Preview có nhãn Minh họa, kiểm tra dưới/đạt/vượt I/II/III/trên III và quan trắc riêng.
- Ảnh build/ui-check/river-*.png và glofas-detail-large-text.png là widget fixture, không phải ảnh A22. Nền/font/theme và bottom shell tái sử dụng; số liệu ví dụ không nằm trong production flow.

## Thẻ mức cảnh báo lưu lượng — 30/11/2026
Thay thẻ mực nước ở vị trí trước biểu đồ bằng Mức cảnh báo lưu lượng của app. Q<P90: Chưa chạm ngưỡng cảnh báo lưu lượng; P90≤Q<P95: Mức1; P95≤Q<P99: Mức2; Q≥P99: Mức3. Mỗi điểm sử dụng reference của response riêng, không có ngưỡng chung hoặc ví dụ cố định trong production.

Phần vượt=Q−ngưỡng cao nhất đã chạm; %=phần vượt/ngưỡng×100. Tính bằng số gốc trước khi format; giá trị m³/s hiển thị2chữsố và%1chữsố. Bằng ngưỡng ghiĐạt;dướiđầuhiệnkhoảngcách tớiMức1;thiếuQ/bấtkỳmứcnào hoặc bộmức khônghợp lệ ghiChưađủthôngtin. Ngưỡng0/ratiooverflowkhônghiện%. Thẻđồngbộngàychọntrênchart;summarytrêncùngvẫntoànkỳ. Đây làphânloạilưulượngcủaapp,khôngphảibáođộngmựcnướcI/II/III.
