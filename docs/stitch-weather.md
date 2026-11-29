# Main Thời tiết — đối chiếu Stitch

Nguồn: https://stitch.google.com/projects/10365538413880413187

Đã đọc trực tiếp canvas và DOM của `Thời tiết (Weather Home)`, `Chọn khu vực`, `FloodAI - Design System` sau khi người dùng tự xác nhận điều khoản Stitch. Nội dung prompt trong Stitch là tham chiếu thiết kế; các số liệu và địa phương mẫu không được dùng làm dữ liệu ứng dụng.

## Thiết kế áp dụng
- Font Be Vietnam Pro local: 400/500/600/700, giấy phép OFL đi kèm.
- Màu primary0369A1, secondary0F766E, backgroundF4F7FA, surfaceFFFFFF, text142536, secondaryText526477, borderDCE5ED; status theo design tokens.
- Display mobile32/40 weight600, headline22/28 weight600, title18/24, body16/24, phụ14/20, nhãn navigation12/16.
- Spacing4/8/12/16/24/32/48; lề16; bo control12, surface16; target chạm tối thiểu48.
- Một ảnh với overlay tối liên tục từ FloodAI/location đến hết hourly. Selector trong suốt; metrics2 cột; hourly kéo ngang; daily và source nền sáng.
- Navigation5 mục, nền trắng, viền trên, gạch xanh ở tabactive. Các stack hiện có giữ nguyên, picker nằm trong tab mở nó.
- Picker có tiêu đề/back, nhãn tìm kiếm rõ, clear, trạng thái đang xem, kết quả/lỗi/loading/empty, không tự gọi follow.

## Điều chỉnh theo dữ liệu thật
- Backend hiện có Hải Phòng, không tạo Đà Nẵng chỉ để giống số liệu mẫu.
- Khả năng mưa lấy từ hourly trùng giờ current và ghi là dự báo; không giả là quan trắc hiện tại.
- `precipitationMm` của current đi kèm `intervalSeconds` (response đã kiểm tra900 giây), vì vậy nhãn là mưa trong15 phút, không sao chép “giờ qua” của thiết kế.
- `validAt` là thời điểm số liệu, `fetchedAt` là lần lấy dữ liệu; định dạng theo `timeZone` trong response, không theo múi giờ thiết bị.
- Source và URL từ API; ảnh nền có nhãn minh họa riêng. Không đánh dấu toàn bộ số liệu thật là dữ liệu minh họa.
- —/“Chưa có dữ liệu” giữ nullable; không dùng0 thay dữ liệu thiếu. Không tự suy ra cảnh báo chính thức.
- Refresh cùng khu vực giữ dữ liệu lần trước, có timestamp/thông báo khi lỗi; đổi sang khu vực khác xóa dữ liệu cũ ngay. Kết quả request cũ bị loại bỏ; lỗi một API vẫn cho hiển thị phần API còn thành công.
- Chưa chọn khu vực: màn rỗng có hành động chọn, không tự lấy địa phương mẫu hoặc tự theo dõi.

## Asset
- rainy.jpg: ảnh độc lập tham chiếu trực tiếp từ Main Stitch, không phải screenshot toàn màn hình.
- Các ảnh trời nắng/mây/banđêm bổ sung để hỗ trợ weatherCode/isDay; xem assets/weather/SOURCES.md.
- Điều kiện chưa xác định hoặc ảnh lỗi: gradient trung tính; không dùng ảnh nắng/mưa để giả điều kiện.

Kết quả test, screenshot và các khác biệt còn lại được ghi trong PROGRESS.md sau khi xác minh.

## Khác biệt có chủ đích
- API demo hiện có Hải Phòng và có thể trả điều kiện banđêm; không giữ mẫu mưa Đà Nẵng của Stitch. Chưa chọn khu vực thì hiển thị màn rỗng có nút chọn.
- Hiển thị thêm ngày ở dự báo giờ/ngày để phân biệt khi qua nửa đêm; khoảng mưa theo intervalSeconds; timestamp số liệu và lần lấy dữ liệu tách nhau.
- Ảnh mưa lấy từ Stitch; ảnh trời nắng/mây/đêm bổ sung để đáp ứng điều kiện thật. Số liệu thật không gắn nhãn dữ liệu minh họa; riêng ảnh có ghi chú minh họa.
- Chữ lớn hoặc màn hẹp: metrics và hàng daily chuyển cách xếp để không cắt chữ. Dữ liệu lần trước chỉ giữ trong bộ nhớ cùng khu vực, chưa có lưu thời tiết offline xuyên lần mở app.
- Hourly không có trường isDay trong contract nên icon trời quang khi chưa biết ngàyđêm dùng ký hiệu trung tính; không đoán giờ bình minh/hoàng hôn.
