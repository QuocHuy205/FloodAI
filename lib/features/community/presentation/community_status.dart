String moderationLabel(String value) => switch (value) {
  'PENDING' => 'Chờ duyệt',
  'APPROVED' => 'Đã duyệt',
  'REJECTED' => 'Bị từ chối',
  'HIDDEN' => 'Đã ẩn',
  _ => 'Chưa xác định trạng thái',
};
