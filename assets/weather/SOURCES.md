# Ảnh nền minh họa thời tiết

Ảnh được đóng gói local, không tải ảnh online khi xem thời tiết. Không ảnh nào là camera của địa phương đang chọn.

- rainy.jpg: ảnh nền tham chiếu từ Main trong dự án Stitch do người dùng cung cấp: https://stitch.google.com/projects/10365538413880413187 (data-stitch-original-src: weather_hanoi_overcast.jpg). Không dùng ảnh chụp giao diện làm asset.
- sunny.jpg: https://images.unsplash.com/photo-1558459659-e68032a67e6d ; nguồn https://unsplash.com/s/photos/sun-blue-sky
- cloudy.jpg: Marcel Strauß, https://unsplash.com/fr/photos/un-ciel-gris-avec-des-nuages-XZrvnK8ZpME ; image photo-1657547481334-457283124f98.
- night.jpg: Barna Bartis, https://unsplash.com/photos/the-night-sky-is-filled-with-stars-and-clouds-3nVThoZ8f4Q ; image photo-1641561608600-3b7225ed1fcf.
- Giấy phép các ảnh bổ sung: https://unsplash.com/license . Font Be Vietnam Pro: Google Fonts, giấy phép OFL trong assets/fonts/OFL.txt.

WeatherScene/WeatherCondition ánh xạ theo mã API và isDay. Mã/ngàyđêm thiếu hoặc không nhận diện dùng gradient trung tính. Ảnh lỗi cũng dùng gradient. Không dùng ảnh để suy ra cảnh báo.

Material Symbols Outlined được đóng gói từ https://github.com/google/material-design-icons/tree/master/variablefont ; mã glyph từ file codepoints chính thức, giấy phép Apache2.0 trong assets/fonts/MATERIAL_SYMBOLS_LICENSE.txt. Các icon Main/picker/navigation dùng cùng font này.


## Cảnh chuyển động bổ sung (28/11/2026)

Video Pexels được dùng làm hình minh họa trong ứng dụng, theo https://www.pexels.com/license/ (đã đọc; cho phép sửa và sử dụng trong app). Không phải camera tại địa phương, không xác nhận địa điểm trên hình là khu vực đang chọn. Không đóng gói clip Mixkit vì các clip đã xem có giấy phép Restricted.

Mỗi tên dưới đây có `motion/<tên>.mp4` và `posters/<tên>.jpg`. Poster lấy từ đầu clip đã xử lý, không từ ảnh chụp giao diện. Tệp gốc chỉ ở build/weather-media-source, không phải asset ứng dụng. Video H.264 Baseline/yuv420p, 540×960, 24 fps, không audio; cắt 8 giây, hòa trộn cuối/đầu 1 giây thành vòng khoảng 7 giây. Tổng video hiện 9,646,843 byte. Nguồn/giấy phép và hash bản đóng gói được lưu trong MEDIA_MANIFEST.json.

- clear_day: https://www.pexels.com/video/sun-shining-bright-under-a-blue-sky-3637061/
- partly_day: https://www.pexels.com/video/sky-blue-clouds-after-rain-1373698/
- cloudy_day: https://www.pexels.com/video/huge-clouds-on-the-sky-1376314/
- overcast_day: https://www.pexels.com/video/a-day-of-heavy-clouds-1444960/
- storm_day: https://www.pexels.com/video/dark-clouds-hovering-the-sky-3840714/
- partly_night: https://www.pexels.com/video/serene-full-moon-through-moody-night-clouds-36489377/
- overcast_night: https://www.pexels.com/video/dramatic-night-skyline-with-dark-clouds-32410710/
- drizzle_day: https://www.pexels.com/video/raindrops-gently-sliding-down-window-pane-39721642/
- drizzle_night: https://www.pexels.com/video/drizzle-19892975/
- rain_day: https://www.pexels.com/video/heavy-rains-falling-outside-5045885/
- heavy_day: https://www.pexels.com/video/green-trees-under-a-heavy-rain-14213658/
- rain_night: https://www.pexels.com/video/rain-falling-6771710/
- heavy_night: https://www.pexels.com/video/street-lamps-on-rainy-evening-5765474/
- fog_day: https://www.pexels.com/video/foggy-forest-4434160/
- fog_night: https://www.pexels.com/video/misty-nighttime-city-street-with-headlights-in-fog-30339954/

Clear-night giữ ảnh night.jpg và nguồn Unsplash đã ghi ở trên; chưa có video trời quang đêm phù hợp. Neutral dùng ảnh nền tĩnh; không suy diễn tuyết hoặc mã lạ thành mưa. overcast_day là clip dự phòng sáng hơn và hiện không được mapping; âm u dùng storm_day (mây xám dày). Giông dùng heavy_day/heavy_night, không dùng tia chớp hoặc hiệu ứng flash. Đây là lựa chọn cảnh mưa giông an toàn, không phải bản đồ/mô phỏng khí tượng vật lý.


## Catalog bầu trời v2 đang dùng
- assets/weather/sky_v2/*.png:60ảnh độc lập do built-in imagegen tạo cho dự án;6buổi x10nhóm weather/neutral. Không phải ảnhcamera hoặc ảnhstock từ nguồnPexels cũ.
- Prompt gốc/corrections và gallery: docs/design-drafts/sky-v2. Manifesthash/kíchthướcgốc: assets/weather/SKY_V2_MANIFEST.json.
- Native941x1672; chưađạtminimum1080x1920. Khôngupscale/cắtcollage. Video/ảnhstockbêntrên được giữlại nhưng Main/thẻkhuvực hiện dùngcatalogsky_v2.

## Nền Android Cinematic Fluid (03/12/2026)

- `motion/mobile_cloudy_night.mp4` và `posters/mobile_cloudy_night.jpg` dùng cảnh trăng xuyên qua mây của Mark Edwin Hedia. Khung dọc 594 × 1056 lấy trực tiếp từ nguồn 1920 × 1080. Vòng phát dài khoảng 8,46 giây. [Clip nguồn trên Pexels](https://www.pexels.com/video/dark-clouds-formation-covering-the-moon-3654535/)
- `motion/mobile_partly_day.mp4` và `posters/mobile_partly_day.jpg` dùng cảnh mây trắng trên nền trời xanh của Cristian Angel. Vùng trời phía trong nguồn dọc 1080 × 1920 được cắt để loại cành cây, sau đó hạ kích thước xuống 720 × 1280. Vòng phát dài khoảng 11,46 giây. [Clip nguồn trên Pexels](https://www.pexels.com/video/a-vertical-video-of-clouds-in-a-blue-sky-4055514/)
- Hai video lặp dùng H.264 Main, yuv420p, 24 FPS cố định và tắt tiếng. Đoạn hòa trộn một giây nối cuối với đầu. JPEG dự phòng lấy từ khung đầu của video đã dựng. Tổng dung lượng hai cặp asset khoảng 2,82 MB. [Giấy phép Pexels](https://www.pexels.com/license/)
- `motion/mobile_overcast_day.mp4` và `posters/mobile_overcast_day.jpg` dùng cảnh mây đen chuyển động của Viktoria B. Khung dọc 540 × 960 lấy trực tiếp từ nguồn 1920 × 1080, bỏ cây và đèn đường. Video H.264 Main, yuv420p, 24 FPS, tắt tiếng, phát vòng 8 giây với đoạn hòa trộn một giây. Mưa hiển thị qua lớp đồ họa của ứng dụng khi điều kiện dự báo phù hợp. [Clip nguồn trên Pexels](https://www.pexels.com/video/video-of-a-dark-and-cloudy-sky-in-timelapse-mode-3786014/) · [Giấy phép Pexels](https://www.pexels.com/license/)

## Video bầu trời Android

- `motion/sky_*.mp4` gồm 54 video dựng từ bộ minh họa `sky_v2`. Mỗi video tương ứng một nhóm thời tiết và một buổi, dịch chuyển theo chu kỳ 8 giây. Trời quang chuyển động chậm và ít hơn các cảnh mây dày, mưa, dông và sương mù. Video H.264 Baseline, 432 × 768, 20 FPS, tắt tiếng.
- Cảnh ít mây ban đêm được ghép từ hai ảnh đêm trong bộ minh họa. Cảnh âm u ban đêm giảm độ sáng. Hai ảnh tĩnh dự phòng lấy từ khung đầu của video tương ứng. Mưa được vẽ riêng trên Android theo cường độ.
