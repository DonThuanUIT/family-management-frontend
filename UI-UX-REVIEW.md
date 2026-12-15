# Đánh giá UI/UX từ ảnh thật R2

## P1-01 · Bộ lọc phạm vi nhánh

Trường rộng 280 px và tên nhánh dùng dấu ba chấm. R2 cho riêng bộ lọc nhánh rộng tối đa 360 px, co theo cột và xuống dòng cả trong danh sách và ở giá trị đang chọn. Giữ nguyên phạm vi được xem và mã nhánh khi lọc.

- [Trước sửa · Desktop](screenshots/reports/E-04-desktop.png)
- Sau sửa · Desktop — [Desktop · R2 · PASS](screenshots/r2/reports/R2-P1-BRANCH-DESKTOP-mxowsxgh-default.png), [Desktop · R2 · PASS](screenshots/r2/reports/R2-P1-BRANCH-DESKTOP-mxowsxgh-menu.png), [Desktop · R2 · PASS](screenshots/r2/reports/R2-P1-BRANCH-DESKTOP-mxowsxgh-selected.png), [Desktop · R2 · PASS](screenshots/r2/reports/R2-P1-BRANCH-DESKTOP-mxowmls9-default.png), [Desktop · R2 · PASS](screenshots/r2/reports/R2-P1-BRANCH-DESKTOP-mxowmls9-menu.png), [Desktop · R2 · PASS](screenshots/r2/reports/R2-P1-BRANCH-DESKTOP-mxowmls9-selected.png), [Desktop · R2 · FAIL](screenshots/r2/reports/R2-P1-BRANCH-DESKTOP-mxowgr5a-default.png), [Desktop · R2 · FAIL](screenshots/r2/reports/R2-P1-BRANCH-DESKTOP-mxowgr5a-observed.png)
- Sau sửa · Tablet — [Tablet · R2 · PASS](screenshots/r2/reports/R2-P1-BRANCH-TABLET-mxowsxgh-default.png), [Tablet · R2 · PASS](screenshots/r2/reports/R2-P1-BRANCH-TABLET-mxowsxgh-menu.png), [Tablet · R2 · PASS](screenshots/r2/reports/R2-P1-BRANCH-TABLET-mxowsxgh-selected.png), [Tablet · R2 · PASS](screenshots/r2/reports/R2-P1-BRANCH-TABLET-mxowmls9-default.png), [Tablet · R2 · PASS](screenshots/r2/reports/R2-P1-BRANCH-TABLET-mxowmls9-menu.png), [Tablet · R2 · PASS](screenshots/r2/reports/R2-P1-BRANCH-TABLET-mxowmls9-selected.png), [Tablet · R2 · FAIL](screenshots/r2/reports/R2-P1-BRANCH-TABLET-mxowgr5a-default.png), [Tablet · R2 · FAIL](screenshots/r2/reports/R2-P1-BRANCH-TABLET-mxowgr5a-observed.png)
- Sau sửa · Mobile — [Mobile · R2 · PASS](screenshots/r2/reports/R2-P1-BRANCH-MOBILE-mxowsxgh-default.png), [Mobile · R2 · PASS](screenshots/r2/reports/R2-P1-BRANCH-MOBILE-mxowsxgh-menu.png), [Mobile · R2 · PASS](screenshots/r2/reports/R2-P1-BRANCH-MOBILE-mxowsxgh-selected.png), [Mobile · R2 · PASS](screenshots/r2/reports/R2-P1-BRANCH-MOBILE-mxowmls9-default.png), [Mobile · R2 · PASS](screenshots/r2/reports/R2-P1-BRANCH-MOBILE-mxowmls9-menu.png), [Mobile · R2 · PASS](screenshots/r2/reports/R2-P1-BRANCH-MOBILE-mxowmls9-selected.png), [Mobile · R2 · FAIL](screenshots/r2/reports/R2-P1-BRANCH-MOBILE-mxowgr5a-default.png), [Mobile · R2 · FAIL](screenshots/r2/reports/R2-P1-BRANCH-MOBILE-mxowgr5a-observed.png)

Lượt đầu runner xác nhận giá trị và request lọc đúng nhưng ảnh mobile cho thấy ô đang chọn vẫn cắt chữ. Ảnh đó được giữ trong lịch sử. Bản cuối tăng chiều cao ô theo số dòng và được kiểm tra lại trên Chrome.

## P1-02 · Trạng thái công việc

“Đang làm” và “Đang thực hiện” dùng cùng giá trị `InProgress`. Bộ đếm, bộ lọc, cột và huy hiệu dùng tên hiển thị “Đang thực hiện”. Hiển thị “Đang thực hiện và quá hạn” khi cột có cả việc quá hạn. Báo cáo tiếp tục dùng tên của trạng thái. Công thức đếm, nhóm thẻ và chuyển trạng thái giữ nguyên.

- [Trước sửa · Desktop](screenshots/tasks/FLOW-02-completed.png)
- Sau sửa · Desktop — [Desktop · R2 · PASS](screenshots/r2/tasks/R2-P1-STATUS-mxowx9ii-board.png), [Desktop · R2 · PASS](screenshots/r2/tasks/R2-P1-STATUS-mxowx9ii-filter.png), [Desktop · R2 · PASS](screenshots/r2/tasks/R2-P1-STATUS-mxowsxgh-board.png), [Desktop · R2 · PASS](screenshots/r2/tasks/R2-P1-STATUS-mxowsxgh-filter.png), [Desktop · R2 · PASS](screenshots/r2/tasks/R2-P1-STATUS-mxowmls9-board.png), [Desktop · R2 · PASS](screenshots/r2/tasks/R2-P1-STATUS-mxowmls9-filter.png), [Desktop · R2 · PASS](screenshots/r2/tasks/R2-P1-STATUS-mxowjg8t-board.png), [Desktop · R2 · PASS](screenshots/r2/tasks/R2-P1-STATUS-mxowjg8t-filter.png), [Desktop · R2 · FAIL](screenshots/r2/tasks/R2-P1-STATUS-mxowgr5a-observed.png)

## Bằng chứng lịch sử

Danh mục Báo cáo trên desktop có tiêu đề và hướng dẫn ngắn, tên báo cáo dễ quét, nút Xem báo cáo nhất quán. Danh mục chuyển sang một cột ở 390×844 và 768×1024. Nội dung các thẻ quan sát được xuống dòng rõ. [Desktop](screenshots/reports/E-02-desktop.png) · [Mobile](screenshots/responsive/E-RESP-mobile-R2.png) · [Tablet](screenshots/responsive/E-RESP-tablet-R2.png)

## P0 · US-31 · Nhập danh sách thành viên

Trưởng tộc đăng nhập rồi mở #/members/import. Breadcrumb ghi Nhập Thành Viên Hàng Loạt nhưng nội dung mở Hồ sơ thành viên và báo nội dung không tồn tại hoặc không được phép xem.

**Ảnh hưởng.** Đường dẫn đã kiểm tra không vào được form chọn tệp, xem trước và xác nhận nhập. API nhập vẫn hoạt động.

**Đề xuất.** Rà thứ tự match trong app_router.dart. Route /members/:memberId ở dòng 286 đứng trước /members/import ở dòng 685. Thêm regression cho deep link tĩnh và giữ kiểm tra quyền.

[Ảnh Chrome](screenshots/members/D-03-import-route-R2.png)

## P1 · US-45 · Công việc

Bảng đưa việc có badge Quá hạn vào cột Đang thực hiện, trong khi ô Đang làm ở trên ghi 0 việc.

**Ảnh hưởng.** Người dùng có thể hiểu số liệu mâu thuẫn hoặc tưởng việc quá hạn vẫn được tính là đang thực hiện.

**Đề xuất.** Làm rõ ở tiêu đề hoặc chú giải cột rằng cột gồm cả việc quá hạn. Giữ công thức đếm hiện có cho tới khi nhóm thống nhất semantics.

[Ảnh Chrome](screenshots/tasks/FLOW-02-completed.png)

## P1 · US-65 · Báo cáo thành viên

Tùy chọn phạm vi đang chọn bị cắt sau “Tất cả các nhánh bạn được” ở chiều rộng 1440 px.

**Ảnh hưởng.** Người dùng mất từ “xem” để hiểu phạm vi của lựa chọn.

**Đề xuất.** Dùng nhãn ngắn hơn có cùng ý nghĩa hoặc tăng khoảng trống trong riêng trường này.

[Ảnh Chrome](screenshots/reports/E-04-desktop.png)

<!-- Lịch sử R1 -->

## Hồ sơ gốc R1

# Đánh giá UI/UX từ ảnh thật

Danh mục Báo cáo trên desktop có tiêu đề và hướng dẫn ngắn, tên báo cáo dễ quét, nút Xem báo cáo nhất quán. Danh mục chuyển sang một cột ở 390×844 và 768×1024. Nội dung các thẻ quan sát được xuống dòng rõ. [Desktop](screenshots/reports/E-02-desktop.png) · [Mobile](screenshots/responsive/E-RESP-mobile-R2.png) · [Tablet](screenshots/responsive/E-RESP-tablet-R2.png)

## P0 · US-31 · Nhập danh sách thành viên

Trưởng tộc đăng nhập rồi mở #/members/import. Breadcrumb ghi Nhập Thành Viên Hàng Loạt nhưng nội dung mở Hồ sơ thành viên và báo nội dung không tồn tại hoặc không được phép xem.

**Ảnh hưởng.** Đường dẫn đã kiểm tra không vào được form chọn tệp, xem trước và xác nhận nhập. API nhập vẫn hoạt động.

**Đề xuất.** Rà thứ tự match trong app_router.dart. Route /members/:memberId ở dòng 286 đứng trước /members/import ở dòng 685. Thêm regression cho deep link tĩnh và giữ kiểm tra quyền.

[Ảnh Chrome](screenshots/members/D-03-import-route-R2.png)

## P1 · US-45 · Công việc

Bảng đưa việc có badge Quá hạn vào cột Đang thực hiện, trong khi ô Đang làm ở trên ghi 0 việc.

**Ảnh hưởng.** Người dùng có thể hiểu số liệu mâu thuẫn hoặc tưởng việc quá hạn vẫn được tính là đang thực hiện.

**Đề xuất.** Làm rõ ở tiêu đề hoặc chú giải cột rằng cột gồm cả việc quá hạn. Giữ công thức đếm hiện có cho tới khi nhóm thống nhất semantics.

[Ảnh Chrome](screenshots/tasks/FLOW-02-completed.png)

## P1 · US-65 · Báo cáo thành viên

Tùy chọn phạm vi đang chọn bị cắt sau “Tất cả các nhánh bạn được” ở chiều rộng 1440 px.

**Ảnh hưởng.** Người dùng mất từ “xem” để hiểu phạm vi của lựa chọn.

**Đề xuất.** Dùng nhãn ngắn hơn có cùng ý nghĩa hoặc tăng khoảng trống trong riêng trường này.

[Ảnh Chrome](screenshots/reports/E-04-desktop.png)
