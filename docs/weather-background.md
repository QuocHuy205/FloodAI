# Nền bầu trời v2 — catalog đang dùng
- Main và thẻ thời tiết khu vực dùng60PNG riêng trong assets/weather/sky_v2: clear,partly,cloudy,overcast,drizzle,rain,heavy_rain,storm,fog,neutral × dawn,morning,noon,afternoon,sunset,night.
- Ảnh minh họa được tạo bằng built-in imagegen cho dự án. Không phải ảnh camera hoặc bằng chứng thời tiết địa phương. Không tải hoặc phụ thuộc CDN khi chạy app. Không cắt từ collage, không upscale. Gallery: docs/design-drafts/sky-v2/gallery.html; prompt gốc và correction fog ở cùng thư mục. SKY_V2_MANIFEST.json ghi file/hash/bytes/kích thước thật.
- Giới hạn bắt buộc ghi rõ: công cụ xuất native941x1672 cho cả60ảnh. Chưa đạt yêu cầu tối thiểu1080x1920/ưu tiên1440x2560. Catalog này đã thay nền theo yêu cầu tiếp tục của người dùng, nhưng không đánh dấu hoàn thành tiêu chí độ phân giải. Không tự chuyển sang CLI có phí/cầnkey khi chưa được chọn rõ.
- WMO được phân loại qua weatherScene hiện có; không so chuỗi tiếng Việt. isDay ưu tiên. Thời điểm ảnh theo validAt+timeZone của quan trắc đang hiển thị, không theo giờ thiết bị/DateTime.now. Backend hiện không có sunrise/sunset nên không thêm field giả.
- Mốc giờ địa phương có cấu hình WeatherPeriodHours:06–07dawn,07–11morning,11–14noon,14–17afternoon,17–18sunset,còn lại night. Đây là xấp xỉ, không phải tính thiên văn. APIisDay=false luônnight; APIisDay=true ngoài khoảng hoặc thiếuzone dùngnoon làm cảnh ngày trung tính về buổi; không gắnmoonvàodữliệuban ngày.
- Ảnh phủ liên tục header qua hourly bằng BoxFit.cover, không méo; overlay nhẹ hơn bản cũ (ngày.38/.36,đêm.20/.24,bottom.62). Daily/source vẫn nền sáng. Chuyển400ms; disableAnimations/accessibleNavigation chuyểnngay. Ảnhlỗi về màu trungtính phùhợp ngàyđêm.
- Không phátvideo ở catalog mới nên không códecoder chạyngầm. Bộ adaptervideo/lifecycle/one-owner cũ và asset nguồn cũ vẫngiữ cho tươngthích/test, khôngđược Main/thẻkhuvực chọn khi cóperiod.
- Main giữ keyareaID, VMxóa current/forecast khi đổiarea và requestguard giữnguyên. Không sửa API client/session/backend/số liệu/theme/font/layout/bottomnav.

## Kiểm tra
-176unit/widget testqua,9liveopt-in skipmặcđịnh; gồm4testperiod và3testcatalog/staticperiodmới. TestnativePNG chỉ xácminh kíchthước gốc hiện có, không chứngminh đạtminimum yêucầu. flutter analyze sạch.
- NativeAndroid integration và screenshotđangchạy; ghi kếtquả thật trong PROGRESS.md sau khi hoànthành. Không coi fixture là APIlive.

## Kết quả native cuối
- Pixel_9_FloodAI API36 emulator5554: cả2lần integration exit0. Lầncuối20fixture +liveĐàNẵng +reducedmotion;22PNG xuất. Đãxem nắngsáng/trưa/hoànghôn/đêmquang/âmu/mưangày/mưađêm vàfog/live, noon/nightxemlạisauchỉnh.
- Gallerytừngasset: docs/design-drafts/sky-v2/gallery.html; galleryMain: screenshots.html cùngthưmục. Chưareviewtrựcquantừngtổhợpcủacả60ảnh hoặcđạtminimumresolution.
- APIđọcthậtgiữnguyên: GET /api/v1/areas, /weather/current?areaId=4, /weather/forecast?areaId=4. Khôngsửabackend.

## Animation mây và mưa (bản tiếp theo)
- Main animate=true giờ dùng SkyWeatherMotion trên ảnh gốc: dịch chuyển toàn cảnh mây rất chậm theo vòng40giây, biên độ ngang1.2%/dọc0.3%, overscan4% và ClipRect để không hở mép. Đây là hiệu ứng pan ảnh bầu trời, không phải mô phỏng từng đám mây độc lập.
- Mưa là các vệt gradient vẽ bằng Canvas, không phải video hoặc chấm hạt:28vệt mưa nhẹ,64mưa vừa,112mưa lớn,128giông theoWeatherScene/WMO hiệncó. Bốtrídeterministic, chiều sâu/độdài/tốcđộ khácnhau, vòng mượt; khôngchớpgiông.
- Cảnh quang/nắng/neutral khôngchạy hiệuứng; cảnhmây/sương/mưa cópan. Khôngthêmfilevideo, downloadhoặcthayảnh/dataAPI. Khôngtựnhậnđây là video cảnhthật.
- Gatechung dừngcontroller thực sự ở tabẩn, routebịche, ngoàiviewport, lifecyclekhôngresumed, disableAnimations/accessibleNavigation. Thẻkhuvựcgiữtĩnh. RepaintBoundary/AnimatedBuilderchild/CustomPainterrepaint chỉ cậpnhật nền, khôngrebuildthôngtinthờitiết.
-179testqua,9liveopt-in skip; analyze sạch.3testmớikiểmtraintensity/clock/tab/route/lifecycle/reducedmotion. TestlayoutMain dùngdisableAnimations=true đểpumpAndSettlekhôngchờloop; kiểmtramotionriêng.
- Nativeintegration đangchạy và ghi clipkiểmtra, kếtquảcuối trongPROGRESS.md. Khôngthayđổigiớihạnảnhgốc941x1672 đãghiởtrên.


### Kiểm tra animation native đã hoàn tất
Pixel_9_FloodAI5554: integrationexit0,24PNG gồmframepairs rain/cloud; nativeclocktiến, tabpause/resume vàgiảmchuyểnđộngheavy qua. Đãxem raindaypair/cloudyframe. Logbuild/sky-animation-integration.log. ClipQAtùychọnghi45s khôngphải FPSbenchmark. Mainthựcđượccàilạisaukiểmtra.
