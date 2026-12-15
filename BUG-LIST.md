# Theo dõi lỗi và bàn giao R3

## Bàn giao authentication · F5 và Ghi nhớ

1. Đăng nhập tài khoản thử qua Chrome, bật **Ghi nhớ**, mở **Hồ sơ**, nhấn F5. Thử thêm mở URL hồ sơ trong tab mới cùng hồ sơ Chrome.
2. Kỳ vọng vẫn vào hồ sơ với phiên còn hiệu lực. R2 thực tế quay về đăng nhập 2/2 lần. Khóa phiên tồn tại trước F5. Không thấy phản hồi 401 hay yêu cầu refresh trong phép đo. [Ca đo và ảnh](GALLERY.html#R2-RELOAD-REMEMBER)
3. Kiểm tra `app_router.dart` tại nhánh redirect khi chưa có phiên, `heritage_app_shell.dart` tại lệnh gọi khôi phục, và `auth_state_provider.dart` tại `restoreSessionIfStored`. Giả thuyết là guard xử lý trước khi phiên đã lưu được khôi phục.
4. Đề xuất cho người phụ trách là chờ kết quả đọc phiên lúc khởi động trước khi quyết định redirect, có trạng thái đang khôi phục và bảo toàn URL đích. Mã xác thực giữ nguyên ở R3.
5. Hồi quy cần có F5 và deep link với Ghi nhớ bật khi phiên còn hạn, Ghi nhớ tắt, phiên hết hạn hoặc bị thu hồi, và context Chrome mới.

## Ca R3 còn thiếu

- Không có ca R3 đã chạy còn thiếu.

## US-27 · Kiểm tra lối vào sinh/tử

P1 đã đóng trong phạm vi hồi quy Chrome. Lịch sử trước sửa bên dưới được giữ để đối chiếu. Chrome đã mở hồ sơ và danh sách thành viên của chi. Ở lượt khoanh vùng trước sửa, thao tác bấm biểu tượng sinh/tử gửi GET đọc danh sách, backend trả HTTP 200, sidebar trở về Tổng quan và hộp thoại không mở. [R3-LIFE-OPEN](GALLERY.html#R3-LIFE-OPEN) · [Ca bộ chọn với fixture API](GALLERY.html#R3-LIFE-PICKER-FIXTURE)

Callback cũ trong `branch_detail_sidebar.dart` chờ `ref.refresh(branchMembersProvider(...).future)`. Ở desktop, `HomeScreen` thay cây và sidebar bằng skeleton khi danh sách chuyển sang loading, làm mất context trước `showDialog`. Bản sửa đọc dữ liệu mới qua repository và giữ sidebar, rồi mở hộp cho đúng chi và thành viên.

# Lỗi, hạn chế và đề xuất R2

## P0 · US-31 · Đã đóng

PR frontend #60 đã merge vào `main` tại `f620afd2740d868371b1911af62c2884186144a2`. Hosted CI trên chính SHA merge đã thành công. Retest FLOW-05 của US-31 P0 được giữ làm bằng chứng hiện hành. Diff PR chỉ có router và test route, còn thay đổi kế tiếp trên main chỉ thuộc bảng mã mời. [PR #60](https://github.com/DonThuanUIT/family-management-frontend/pull/60) · [Hosted CI](https://github.com/DonThuanUIT/family-management-frontend/actions/runs/49582894924) · [FLOW-05](US-31-P0-R1/RESULT.md)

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

## Tải lại trang · Bàn giao xác thực dùng chung

- **Bật Ghi nhớ** — Quan sát: đăng nhập (461 ms), tab mới: đăng nhập, đăng nhập (399 ms). Có khóa phiên trước F5: có, có. Phản hồi refresh hoặc 401: không có. [Desktop · R2 · PASS](screenshots/r2/session/reload-mxox0nr3-true.png), [Desktop · R2 · FAIL](screenshots/r2/session/reload-mxowx9ii-true.png), [Desktop · R2 · FAIL](screenshots/r2/session/reload-mxowsxgh-true.png), [Desktop · R2 · FAIL](screenshots/r2/session/reload-mxowmls9-true.png), [Desktop · R2 · FAIL](screenshots/r2/session/reload-mxowjg8t-true.png), [Desktop · R2 · FAIL](screenshots/r2/session/reload-mxowgr5a-true.png)
- **Tắt Ghi nhớ** — Quan sát: đăng nhập (655 ms), tab mới: đăng nhập, đăng nhập (529 ms). Có khóa phiên trước F5: không, không. Phản hồi refresh hoặc 401: không có. [Desktop · R2 · PASS](screenshots/r2/session/reload-mxox0nr3-false.png), [Desktop · R2 · FAIL](screenshots/r2/session/reload-mxowx9ii-false.png), [Desktop · R2 · FAIL](screenshots/r2/session/reload-mxowsxgh-false.png), [Desktop · R2 · FAIL](screenshots/r2/session/reload-mxowmls9-false.png), [Desktop · R2 · FAIL](screenshots/r2/session/reload-mxowjg8t-false.png)
- **Context Chrome mới** — Phiên Chrome mới không có phiên đã lưu được đưa về màn đăng nhập. —

Phép đo độc lập với tài khoản Trưởng tộc đưa Chrome về đăng nhập trong khoảng 3 giây ngay sau khi vừa đăng nhập và mở Hồ sơ. Khóa phiên đã tồn tại khi bật Ghi nhớ, không tồn tại khi tắt. Không quan sát phản hồi 401 hoặc gọi refresh lúc tải lại. Kết quả với Ghi nhớ phù hợp lỗi khôi phục phiên phía frontend, không phù hợp hết hạn token trong lượt thử. Router quyết định chuyển về đăng nhập dựa vào trạng thái trong bộ nhớ. Lệnh đọc phiên đã lưu chạy khi khung bảo vệ được dựng. Nếu trạng thái ban đầu chưa được khôi phục, route bảo vệ có thể chuyển hướng trước khi bước đọc phiên được gọi. Ảnh hưởng là người dùng đang ở màn hình bảo vệ có thể mất ngữ cảnh và phải đăng nhập lại. Giữ nguyên mã xác thực.

## Blocker của bộ tự động hóa đã vượt qua

- **HARNESS-R2-REGISTRATION** — đã tiếp tục thành công ở [R2-REG-CREATE](GALLERY.html#R2-REG-CREATE).
- **HARNESS-R2-REPORTS** — đã tiếp tục thành công ở [R2-P1-BRANCH-DESKTOP](GALLERY.html#R2-P1-BRANCH-DESKTOP).
- **HARNESS-R2-RELOAD** — đã tiếp tục thành công ở [R2-RELOAD-REMEMBER](GALLERY.html#R2-RELOAD-REMEMBER).

## Ca R2 chưa đạt hoặc còn bị chặn

- **R2-MEMBER-LIFE-SCREEN · FAIL** · Visual QA · live — Hết thời gian chờ màn hình hoặc thao tác.

<!-- Lịch sử R1 -->

## Hồ sơ gốc R1

# Lỗi, hạn chế và đề xuất

- P0: 1 lỗi cản trở US-31.
- P1: 2 vấn đề hiển thị.
- P2: chưa đề xuất thêm.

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

## Ca cần điều tra hoặc còn bị chặn

Timeout trình duyệt và thiếu fixture là hạn chế của lần chạy cho tới khi có bằng chứng phân biệt lỗi sản phẩm và lỗi tự động hóa.

- **C-02 · FAIL** — Màn hình thực có nội dung dự kiến và ảnh desktop. Hết thời gian chờ màn hình hoặc thao tác.
- **D-03 · FAIL** — Màn hình thực có nội dung dự kiến và ảnh desktop. Hết thời gian chờ màn hình hoặc thao tác.
- **FLOW-01-UI · FAIL** — Đăng ký bằng Chrome, đối chiếu tổng hợp và tạo tệp báo cáo. Hết thời gian chờ màn hình hoặc thao tác.
- **FLOW-03-API · FAIL** — Việc qua hạn xuất hiện trong báo cáo và có thể hoàn thành. Hết thời gian chờ màn hình hoặc thao tác.
- **FLOW-04-CROSS · BLOCKED** — Người khác xem tùy chọn chia sẻ bật/tắt đúng phạm vi. Unavailable người xem thường không có quyền quản lý hồ sơ này
- **FLOW-05-IMPORT · FAIL** — Xem trước CSV với dòng lỗi, nhập đúng dòng hợp lệ, đối chiếu báo cáo. Wrong valid row count

0 !== 1

- **E-RESP-Mobile · FAIL** — Danh mục báo cáo hiển thị ở viewport 390×844. Hết thời gian chờ màn hình hoặc thao tác.
- **E-RESP-Tablet · FAIL** — Danh mục báo cáo hiển thị ở viewport 768×1024. Hết thời gian chờ màn hình hoặc thao tác.
- **D-03-RECHECK · FAIL** — Điều hướng vào màn nhập thành viên bằng Trưởng tộc. Hết thời gian chờ màn hình hoặc thao tác.
- **FLOW-01-UI-R2 · FAIL** — Đăng ký bằng Chrome, đối chiếu tổng hợp và tạo tệp báo cáo. Hết thời gian chờ màn hình hoặc thao tác.
- **D-03-RECHECK-R2 · FAIL** — Điều hướng vào màn nhập thành viên bằng Trưởng tộc. Hết thời gian chờ màn hình hoặc thao tác.
- **FLOW-05-UI · FAIL** — Tải CSV qua file picker, xác nhận nhập bằng UI và thấy hồ sơ trong báo cáo. Expected UI at step màn nhập và nút chọn tệp but locator timed out
- **FLOW-02-UI-CREATE · FAIL** — Tạo việc qua Chrome, thực hiện vòng đời và thấy số liệu cập nhật. Hết thời gian chờ màn hình hoặc thao tác.
- **A-02-CLOSE · FAIL** — Hủy đăng ký trước khi chốt và từ chối đăng ký sau khi chốt. HTTP 401 for POST /events/EVTMXOU0FFOZ4QCEA/registrations
- **E-CHART-TASK · FAIL** — Chọn sự kiện thử và hiển thị báo cáo có dữ liệu thực. Hết thời gian chờ màn hình hoặc thao tác.
- **E-CHART-ATTENDANCE · FAIL** — Chọn sự kiện thử và hiển thị báo cáo có dữ liệu thực. Hết thời gian chờ màn hình hoặc thao tác.
