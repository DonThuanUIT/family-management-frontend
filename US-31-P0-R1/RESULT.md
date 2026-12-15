# US-31 P0 · Kết quả FLOW-05 R1

**VERIFIED trong phạm vi đã duyệt.** Route tĩnh `/members/import` được đặt trước `/members/:memberId` trong cùng ShellRoute. Route hồ sơ theo mã và điều kiện phân quyền hiện hành được giữ nguyên. Frontend dùng mốc `9f7afdf` cộng bản sửa cục bộ, backend dùng `f75241e`.

## Kiểm thử hồi quy

- Trước sửa, test router production xác nhận `/members/import` khớp sai `member-detail`. Hai ca hồ sơ theo mã và redirect quyền đạt. Log trước sửa (hồ sơ cục bộ) · [Ảnh lỗi gốc](../screenshots/members/D-03-import-route-R2.png)
- Sau sửa, 32 test đạt, gồm ba ca router, bộ test nhập thành viên và tích hợp báo cáo. Kiểm tra định dạng, `git diff --check` và build Flutter Web đều đạt. Log sau sửa (hồ sơ cục bộ)

## FLOW-05 trên Chrome và PostgreSQL mới

| Tiêu chí | Kết quả | Bằng chứng |
|---|---|---|
| AC01 · Mở đúng màn nhập, tải mẫu và đọc CSV/XLSX | Route trực tiếp hiện form. Chrome tải mẫu XLSX, sau đó đọc hai tệp thử qua hộp chọn tệp. | [Màn nhập](screenshots/01-man-nhap-desktop.png) · [Mẫu Excel](evidence/mau-nhap-thanh-vien.xlsx) · [Fixture CSV](evidence/fixture.csv) · [Fixture Excel](evidence/fixture.xlsx) |
| AC02–03 · Xem trước và báo lỗi từng dòng | Mỗi tệp cho một dòng hợp lệ và một dòng thiếu nhánh. Kiểm tra chỉ đọc cho thấy hồ sơ hợp lệ chưa có trong báo cáo ở thời điểm xem trước. | [CSV](screenshots/02-csv-xem-truoc.png) · [Excel](screenshots/04-excel-xem-truoc.png) |
| AC04 · Xác nhận chỉ nhập dòng hợp lệ | Nhấn “Nhập 1 thành viên” trong Chrome cho mỗi tệp. Tổng cộng hai hồ sơ hợp lệ được lưu. Hai dòng lỗi không có trong báo cáo. | [Kết quả CSV](screenshots/03-csv-ket-qua.png) · [Kết quả Excel](screenshots/05-excel-ket-qua.png) |
| AC05 · Vai trò | Trưởng tộc thực hiện được toàn bộ luồng. Thành viên thường mở cùng deep link bị chuyển về trang chính. | [Kiểm tra quyền trên Chrome](screenshots/09-thanh-vien-thuong-bi-chan.png) |
| Đọc lại và đối chiếu báo cáo | Sau khi đóng Chrome, đăng nhập bằng phiên Chrome mới và mở lại hai hồ sơ theo mã. Báo cáo thành viên hiển thị cả hai tên đã nhập và tổng số thành viên là 5, gồm 3 seed và 2 mới. | [Hồ sơ sau mở lại](screenshots/07-ho-so-sau-tai-lai.png) · [Hai hồ sơ trong báo cáo](screenshots/10-hai-dong-bao-cao.png) |

Nhật ký cuối có 13 lần kiểm tra đạt và 1 lần tải lại quay về màn đăng nhập. Lần đó được giữ để truy vết, sau đó kiểm tra đọc lại thành công bằng phiên Chrome mới. Việc lưu và đọc lại dữ liệu được xác minh. Việc giữ nguyên phiên đăng nhập qua tải lại không nằm trong bản sửa. [Nhật ký thao tác](evidence/flow-05-results.json) · [Ảnh lần tải lại yêu cầu đăng nhập](screenshots/06-loi-flow05-member-reload.png)

Đã dừng FE và BE cục bộ, xác minh container PostgreSQL mang nhãn US-31 R1 đã được xóa. Thay đổi chỉ nằm ở router và test mới trong worktree riêng. Backend và các lỗi P1 được giữ nguyên.

## Nghiệm thu và PR · 15/12/2026

Người dùng nghiệm thu bản sửa P0 US-31. [PR frontend #60](https://github.com/DonThuanUIT/family-management-frontend/pull/60) mở vào `main`, commit `dd79e52d01142f6ad3844bdad156e018f1ee8167`. Mô tả PR có bảng kết quả FLOW-05 và giới hạn đăng nhập lại.

PR dùng mốc `main` là `1bde1ae`. Hai tệp sửa khớp nội dung bản đã chạy FLOW-05. Trên nhánh PR, 32 test liên quan chạy lại và đều đạt. Log test trên nhánh PR (hồ sơ cục bộ)

Hosted CI hoàn tất trên commit của PR. Frontend quality, Frontend Web release và frontend-merge-gate đều đạt. PR đang mở để người dùng review và merge. [GitHub Actions](https://github.com/DonThuanUIT/family-management-frontend/actions/runs/49581391662)

## Đóng US-31 P0 · POST-MVP-E2E R2

PR #60 đã merge vào main tại SHA f620afd2740d868371b1911af62c2884186144a2. Hosted CI sau merge trên chính SHA đó đã thành công. FLOW-05 ở trên được giữ làm bằng chứng xác minh bản sửa và xuất hiện cùng các lần chạy trước trong Gallery. [PR #60](https://github.com/DonThuanUIT/family-management-frontend/pull/60) · [CI trên main](https://github.com/DonThuanUIT/family-management-frontend/actions/runs/49582894924) · [Gallery](../GALLERY.html)
