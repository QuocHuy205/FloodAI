# Chọn địa phương theo vị trí

Main có nút Dùng vị trí hiện tại và chọn thủ công. Lần đầu mở app không tự xin quyền hoặc đọc GPS.
Sau khi người dùng bật chế độ vị trí, app lấy vị trí một lần khi mở lại hoặc quay lại app ở tab Thời tiết
(tối thiểu 1 phút giữa hai lần), chỉ kiểm tra quyền hiện có; không tự hiện hộp xin quyền lần nữa.
Chọn địa phương thủ công tắt chế độ vị trí và được nhớ cho lần mở sau.

Flutter gọi GET /api/v1/areas/resolve-location với latitude,longitude,accuracyMeters.
Chỉ MATCHED với area có tọa độ thời tiết mới được dùng. Gần ranh giới, ngoài dữ liệu, thiếu địa phương,
quyền bị từ chối, GPS tắt, vị trí cũ/không đủ chính xác hoặc lỗi server đều có đường chọn thủ công.
Chọn xem không follow. Request GPS/resolve đến muộn không ghi đè lựa chọn thủ công mới hơn.

Kho lựa chọn riêng trong secure storage chỉ giữ mode và areaCode, không giữ GPS hoặc lịch sử di chuyển.
Backend tra polygon offline từ OCHA/HDX COD-AB v02 (valid 2025-09-25); không gửi GPS sang geocoder khác.
Nguồn: https://data.humdata.org/dataset/cod-ab-vnm — GSO/OCHA ROAP, CC BY 3.0 IGO.
Địa giới tham chiếu không dùng để xác định ranh pháp lý hoặc địa chỉ xã/phường. Thời tiết vẫn dùng
điểm đại diện của tỉnh đã có trên backend, không phải dự báo tại chính tọa độ GPS.

Android dùng geolocator14.0.2, implementation Android5.0.2 tương thích AGP8 của project.
Chỉ khai báo coarse/fine foreground; không background location, không dùng position stream.
Người dùng có thể cấp vị trí gần đúng; gần ranh giới có thể cần chọn thủ công.
iOS có NSLocationWhenInUseUsageDescription, chưa build/test trên macOS; khi đóng gói cần kiểm tra
cấu hình geolocator_apple (BYPASS_PERMISSION_LOCATION_ALWAYS=1 nếu dùng CocoaPods) và quyền thực tế.

Backend cần restart bản mới để có endpoint trước khi dùng APK này qua tunnel.
Không cần migration hoặc chạy lại import tỉnh. Server kiểm thử riêng dùng cổng5291.
