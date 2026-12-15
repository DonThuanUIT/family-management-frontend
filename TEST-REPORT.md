# Kết quả POST-MVP-E2E R2

**Trạng thái PARTIAL.** Có bằng chứng từ ứng dụng thật với frontend, backend và PostgreSQL riêng. Các kiểm tra mở màn hình chỉ xác nhận màn hình đã render. Các luồng chỉ đi qua API hoặc kết hợp API và giao diện giữ nhãn tương ứng.

- 80 ca duy nhất trong 176 lượt ghi nhận · 70 PASS · 7 FAIL · 3 BLOCKED · 0 NOT_RUN.
- 167 ảnh Chrome có liên kết, bao phủ 17/17 US với ít nhất một ảnh. Mỗi ảnh ghi kích thước, revision và kết quả của lượt chụp.
- Theo nguồn bằng chứng hiện hành — API + DB 12, API + DB + Visual QA 4, API + DB · tệp xuất 1, E2E 41, HARNESS 3, HARNESS · tài liệu 1, Visual QA · live 18.
- Riêng R2 có 23 ca E2E qua UI Chrome · 23 PASS · 0 FAIL · 0 BLOCKED. Bảng bên dưới ghi rõ các ca chỉ quan sát giao diện hoặc bị chặn bởi công cụ.
- R2 dùng frontend `ceb1d3e` cộng diff hai lỗi P1, backend `f75241e` và PostgreSQL 16 mới với Flyway V43. Backend `18100` và frontend `13100` chỉ ở loopback. Dữ liệu dùng seed và fixture tổng hợp.
- Đã xác minh hai cổng R2 ngừng lắng nghe và container PostgreSQL mang nhãn R2 đã được gỡ sau lượt thử.

## US-31 P0 · Đã đóng

PR frontend #60 đã merge vào `main` tại `f620afd2740d868371b1911af62c2884186144a2`. Hosted CI trên chính SHA merge đã thành công. Retest FLOW-05 của US-31 P0 được giữ làm bằng chứng hiện hành. Diff PR chỉ có router và test route, còn thay đổi kế tiếp trên main chỉ thuộc bảng mã mời. [PR #60](https://github.com/DonThuanUIT/family-management-frontend/pull/60) · [Hosted CI](https://github.com/DonThuanUIT/family-management-frontend/actions/runs/49582894924) · [FLOW-05](US-31-P0-R1/RESULT.md)

## Kết quả bổ sung R2 qua Chrome

| Ca | Nguồn | Kết quả | Quan sát hoặc blocker |
|---|---|---|---|
| HARNESS-R2-REGISTRATION | HARNESS | BLOCKED | Unavailable lượt thử registration bị gián đoạn khi chuẩn bị. Chrome chờ quá thời gian: locator.fill:  |
| HARNESS-R2-RELOAD | HARNESS | BLOCKED | Unavailable lượt thử reload bị gián đoạn khi chuẩn bị. |
| HARNESS-R2-REPORTS | HARNESS | BLOCKED | Unavailable lượt thử reports bị gián đoạn khi chuẩn bị. HTTP 409 for POST /branches/BRNMXOWKBGITG2WZ2/members |
| R2-MEMBER-ADD-SCREEN | Visual QA · live | PASS | Chrome mở hộp thêm hồ sơ tại nhánh đang chọn. |
| R2-MEMBER-LIFE-SCREEN | Visual QA · live | FAIL | Hết thời gian chờ màn hình hoặc thao tác. |
| R2-P1-BRANCH-DESKTOP | E2E | PASS | Chrome hiển thị tùy chọn dài và chọn đúng mã nhánh ở 1440×900. |
| R2-P1-BRANCH-MOBILE | E2E | PASS | Chrome hiển thị tùy chọn dài và chọn đúng mã nhánh ở 390×844. |
| R2-P1-BRANCH-TABLET | E2E | PASS | Chrome hiển thị tùy chọn dài và chọn đúng mã nhánh ở 768×1024. |
| R2-P1-STATUS | E2E | PASS | Cột nêu rõ gồm việc quá hạn, bộ lọc “Đang thực hiện” chỉ giữ việc InProgress. Đối chiếu với dữ liệu báo cáo backend. |
| R2-PRIVACY | E2E | PASS | Đã đổi công tắc và lưu bằng Chrome. Backend trả đúng giá trị mới. |
| R2-PROFILE | E2E | PASS | Chrome lưu địa chỉ thử và dữ liệu đã lưu được đọc lại từ backend. |
| R2-REG-CANCEL | E2E | PASS | Chrome xác nhận hủy, nút đăng ký xuất hiện lại và tổng hợp backend trở về 0. |
| R2-REG-CREATE | E2E | PASS | Chrome lưu đăng ký. Tổng hợp backend đọc lại là 2 người. |
| R2-REG-EDIT | E2E | PASS | Chrome lưu thay đổi và tổng hợp backend tăng lên 3 người. |
| R2-REG-LIMIT-SCREEN | Visual QA · live | PASS | Đã mở form cấu hình sự kiện trong Chrome và quan sát trường hạn đăng ký. |
| R2-REG-SUMMARY | E2E | PASS | Chrome mở tổng hợp tham dự của sự kiện thử sau chỉnh sửa. |
| R2-RELOAD-FRESH | E2E | PASS | Phiên Chrome mới không có phiên đã lưu được đưa về màn đăng nhập. |
| R2-RELOAD-NO-REMEMBER | E2E | PASS | Quan sát: đăng nhập (655 ms), tab mới: đăng nhập, đăng nhập (529 ms). Có khóa phiên trước F5: không, không. Phản hồi refresh hoặc 401: không có. |
| R2-RELOAD-REMEMBER | E2E | PASS | Quan sát: đăng nhập (461 ms), tab mới: đăng nhập, đăng nhập (399 ms). Có khóa phiên trước F5: có, có. Phản hồi refresh hoặc 401: không có. |
| R2-REPORT-ATTENDANCE | E2E | PASS | Chrome hiển thị tổng hợp của sự kiện đã chọn và tải tệp XLSX có worksheet. |
| R2-REPORT-HUB | Visual QA · live | PASS | Danh mục báo cáo hiển thị trong phiên Trưởng tộc. |
| R2-REPORT-MEMBER-EXPORT | E2E | PASS | Chrome khởi tạo và tải tệp XLSX có cấu trúc worksheet. |
| R2-REPORT-TASK | E2E | PASS | Lọc sự kiện và trạng thái trong Chrome, hiển thị tiến độ, tải XLSX có worksheet. |
| R2-REPORT-TREE | E2E | PASS | Chrome chọn nhánh và hiển thị thành viên trong phạm vi báo cáo cây. |
| R2-TASK-ACCEPT | E2E | PASS | Thành viên nhấn “Nhận việc” trong Chrome. Backend lưu phản hồi Accepted. |
| R2-TASK-ASSIGN | E2E | PASS | Chrome lưu đúng thành viên đã chọn. Công việc hiển thị “Chờ nhận việc”. |
| R2-TASK-COMPLETE | E2E | PASS | Chrome hiển thị “Đã hoàn thành”. Backend lưu trạng thái Completed. |
| R2-TASK-CREATE | E2E | PASS | Chrome tạo công việc. Backend đọc lại dự toán 1.250.000 ₫. |
| R2-TASK-OVERDUE | E2E | PASS | Việc đã quá hạn được hoàn thành qua Chrome. Báo cáo backend đổi từ Overdue sang Completed. |
| R2-TASK-PROGRESS | E2E | PASS | Chrome hiển thị 70% và backend đọc lại đúng tiến độ đã lưu. |

## Sự cố và giới hạn

- **Lỗi sản phẩm đã xử lý** — P0 US-31, P1-01 và P1-02. [Ảnh đối chiếu](UI-UX-REVIEW.md)
- **Lỗi tự động hóa trong lịch sử** — locator chưa khớp accessibility Flutter, dữ liệu fixture cũ và danh sách công việc cần làm mới sau khi thêm fixture qua API. Xem từng lần thử trong [TEST-CASES.md](TEST-CASES.md).
- **Tải lại trang và các ca còn hở** — [BUG-LIST.md](BUG-LIST.md).
- Ca đo tải lại được đánh giá theo việc thu được quan sát. Kết quả PASS của phép đo với “Ghi nhớ” xác nhận đã tái hiện sự cố, không xác nhận giữ được phiên.

## Năm luồng · Tóm tắt lịch sử R1

- **FLOW-01** — Kiểm tra hỗn hợp API + giao diện, chưa hoàn thành toàn bộ trên UI
- **FLOW-02** — Kiểm tra hỗn hợp API + giao diện, chưa hoàn thành toàn bộ trên UI
- **FLOW-03** — Xác minh Quá hạn rồi Hoàn thành bằng báo cáo API, có ảnh UI danh sách nếu đã chụp.
- **FLOW-04** — Hồ sơ, quyền chia sẻ và xem lại từ vai trò thứ hai đã được kiểm tra với API thật và ảnh giao diện.
- **FLOW-05** — Xem trước, nhập và đọc lại báo cáo bằng API. Đường đi UI được ghi riêng.

## Đối chiếu 17 US

| US | Màn hình | Ca theo kết quả hiện hành | Phạm vi cần đối chiếu |
|---|---|---|---|
| US-06 | Đăng ký tham dự | R2-REG-CANCEL PASS, R2-REG-CREATE PASS, R2-REG-EDIT PASS, A-01 PASS, A-SETUP PASS, FLOW-01 PASS, FLOW-01-UI FAIL | Danh sách đăng ký và suất ăn; kiểm tra validation ngay trên form. |
| US-07 | Tạo và phân công công việc | R2-P1-STATUS PASS, R2-TASK-ACCEPT PASS, R2-TASK-ASSIGN PASS, R2-TASK-COMPLETE PASS, R2-TASK-CREATE PASS, R2-TASK-PROGRESS PASS, B-01 PASS, B-02-FORM PASS, B-SETUP PASS, FLOW-02 PASS, FLOW-02-UI-CREATE FAIL | Paste, Backspace, ký hiệu ₫, hạn chót và người phụ trách. |
| US-20 | Danh mục báo cáo | R2-REPORT-ATTENDANCE PASS, R2-REPORT-HUB PASS, R2-REPORT-MEMBER-EXPORT PASS, R2-REPORT-TASK PASS, R2-REPORT-TREE PASS, E-01 PASS, E-02 PASS, E-RESP-Mobile PASS, E-RESP-Tablet PASS | Tên báo cáo, phạm vi lựa chọn, quyền và xuất tệp theo loại. |
| US-22 | Hồ sơ cá nhân | R2-PROFILE PASS, R2-RELOAD-FRESH PASS, R2-RELOAD-NO-REMEMBER PASS, R2-RELOAD-REMEMBER PASS, C-01 PASS, C-02 PASS, C-04-PASSWORD PASS, FLOW-04-CROSS PASS | Chỉnh thông tin, kiểm tra validation, đổi mật khẩu thử và tải lại. |
| US-25 | Quyền riêng tư | R2-PRIVACY PASS, C-01 PASS, C-03 PASS, FLOW-04-CROSS PASS | Kiểm tra xem trước và dữ liệu có hoặc không xuất hiện khi đổi quyền. |
| US-26 | Thành viên | R2-MEMBER-ADD-SCREEN PASS, D-01 PASS, D-04-MEMBER-DETAIL PASS | Thêm, sửa, trường bắt buộc và xác nhận xuất hiện đúng nhánh. |
| US-27 | Tình trạng thành viên | R2-MEMBER-LIFE-SCREEN FAIL, D-01 PASS, D-04-MEMBER-DETAIL PASS | Ngày mất, ngày giỗ âm lịch và lịch sử đóng góp. |
| US-31 | Nhập danh sách | D-03 PASS, FLOW05-CSV-CONFIRM PASS, FLOW05-CSV-PREVIEW PASS, FLOW05-Excel-CONFIRM PASS, FLOW05-Excel-PREVIEW PASS, FLOW05-LOGIN PASS, FLOW05-MEMBER-RELOAD FAIL, FLOW05-MEMBER-REREAD PASS, FLOW05-RELOGIN PASS, FLOW05-REPORT-ROWS PASS, FLOW05-REPORT-UI PASS, FLOW05-ROLE PASS, FLOW05-TEMPLATE PASS, D-01 PASS, D-02 PASS, FLOW-05-IMPORT PASS, FLOW-05-UI FAIL | Excel/CSV, dòng lỗi, xác nhận hồ sơ hợp lệ và xuất hiện trong báo cáo. |
| US-41 | Chỉnh sửa và hủy đăng ký | R2-REG-CANCEL PASS, R2-REG-CREATE PASS, R2-REG-EDIT PASS, A-01 PASS, A-02-CLOSE PASS, A-SETUP PASS, FLOW-01 PASS, FLOW-01-UI FAIL | Sửa, hủy, sau khi chốt và kiểm tra quyền đối với đăng ký khác. |
| US-42 | Tổng hợp tham dự | R2-REG-CANCEL PASS, R2-REG-CREATE PASS, R2-REG-EDIT PASS, R2-REG-SUMMARY PASS, R2-REPORT-ATTENDANCE PASS, A-01 PASS, A-02-CLOSE PASS, A-SETUP PASS, E-EXPORT-CONTENT PASS, FLOW-01 PASS, FLOW-01-UI FAIL | Tổng người, gia đình, nhu cầu; lọc theo nhánh và xuất. |
| US-43 | Hạn và sức chứa | R2-REG-CANCEL PASS, R2-REG-CREATE PASS, R2-REG-EDIT PASS, R2-REG-LIMIT-SCREEN PASS, A-01 PASS, A-02-CLOSE PASS, A-SETUP PASS, FLOW-01 PASS, FLOW-01-UI FAIL | Đặt giới hạn, từ chối quá hạn/đủ chỗ và thông báo. |
| US-44 | Nhận hoặc từ chối việc | R2-P1-STATUS PASS, R2-TASK-ACCEPT PASS, R2-TASK-ASSIGN PASS, R2-TASK-COMPLETE PASS, R2-TASK-CREATE PASS, R2-TASK-PROGRESS PASS, B-01 PASS, B-SETUP PASS, FLOW-02 PASS, FLOW-02-UI-CREATE FAIL | Nhận, thử từ chối có lý do và kiểm tra trạng thái sau cập nhật. |
| US-45 | Cập nhật và hoàn thành | R2-P1-STATUS PASS, R2-TASK-ACCEPT PASS, R2-TASK-ASSIGN PASS, R2-TASK-COMPLETE PASS, R2-TASK-CREATE PASS, R2-TASK-OVERDUE PASS, R2-TASK-PROGRESS PASS, B-01 PASS, B-SETUP PASS, FLOW-02 PASS, FLOW-02-UI-CREATE FAIL, FLOW-03-API PASS | Tiến độ, ghi chú, hoàn thành kể cả quá hạn và tải lại. |
| US-64 | Báo cáo cây gia phả | R2-P1-BRANCH-DESKTOP PASS, R2-P1-BRANCH-MOBILE PASS, R2-P1-BRANCH-TABLET PASS, R2-REPORT-TREE PASS, E-01 PASS, E-03 PASS, E-EXPORT-CONTENT PASS | Toàn cây, một nhánh, xem và in. |
| US-65 | Báo cáo thành viên | R2-P1-BRANCH-DESKTOP PASS, R2-P1-BRANCH-MOBILE PASS, R2-P1-BRANCH-TABLET PASS, R2-REPORT-MEMBER-EXPORT PASS, FLOW05-REPORT-ROWS PASS, FLOW05-REPORT-UI PASS, E-01 PASS, E-04 PASS, FLOW-05-IMPORT PASS, FLOW-05-UI FAIL | Phân nhóm, số lượng, tình trạng sống/mất và quyền. |
| US-66 | Báo cáo tham dự | R2-REG-CANCEL PASS, R2-REG-CREATE PASS, R2-REG-EDIT PASS, R2-REG-SUMMARY PASS, R2-REPORT-ATTENDANCE PASS, A-01 PASS, A-02-CLOSE PASS, A-SETUP PASS, E-01 PASS, E-05 PASS, E-CHART-ATTENDANCE FAIL, E-EXPORT-CONTENT PASS, FLOW-01 PASS, FLOW-01-UI FAIL | Đối chiếu người và suất ăn, lọc, biểu đồ và xuất. |
| US-67 | Báo cáo tiến độ | R2-P1-STATUS PASS, R2-REPORT-TASK PASS, R2-TASK-ACCEPT PASS, R2-TASK-ASSIGN PASS, R2-TASK-COMPLETE PASS, R2-TASK-CREATE PASS, R2-TASK-OVERDUE PASS, R2-TASK-PROGRESS PASS, B-01 PASS, B-SETUP PASS, E-01 PASS, E-06 PASS, E-CHART-TASK FAIL, FLOW-02 PASS, FLOW-02-UI-CREATE FAIL, FLOW-03-API PASS | Trạng thái, người phụ trách, hạn, mức trễ và đối chiếu biểu đồ. |

Cột cuối là checklist nghiệm thu để đối chiếu cùng từng ca. Một hay nhiều ca PASS chỉ xác nhận phần được thực hiện. Xem chi tiết tại [TEST-CASES.md](TEST-CASES.md) và [GALLERY.html](GALLERY.html).

## Giới hạn xác minh

- Đã chạy FE, BE và PostgreSQL thật với seed thử trên máy. Các bước ghi qua API được ghi rõ theo từng ca. Ca mở màn hình hoặc chụp ảnh không chứng minh đã hoàn tất hành vi nghiệp vụ.
- Chưa xác minh riêng người từ chối công việc, biên đúng thời hạn đăng ký, thông báo gửi đi hay trạng thái công việc sau khi sự kiện đã bắt đầu trên giao diện.
- Chrome đã mở form thêm thành viên và có ảnh hồ sơ US-26/27. Lượt R2 chưa mở được hộp ghi nhận sinh/tử bằng bộ tự động hóa. Kết quả thao tác lưu ngày mất hiện đến từ API R1.
- Chưa xác minh toàn bộ tổ hợp vai trò Quản trị viên, Ban tổ chức và Thủ quỹ, lịch sử đóng góp sau khi ghi ngày mất, và bất biến liên quan tài chính.
- Chưa bấm in trên máy in thật. Một workbook xuất đã được mở bằng trình đọc ZIP/XML và đối chiếu các giá trị 4 người, 3 suất mặn, 1 suất chay. Có [XLSX tham dự](evidence/attendance-r1.xlsx) và [PDF gia phả](evidence/genealogy-r1.pdf). Các phép thử ở định dạng khác chưa kiểm kê nội dung từng ô.
- Ảnh responsive thể hiện các màn hình và kích thước đã ghi tại từng ca. Độ phủ ảnh theo US không tương đương độ phủ mọi trạng thái và khả năng thao tác của US đó.
- Các lượt locator hết thời gian và các điều kiện fixture thiếu nằm trong lịch sử; chỉ kết luận lỗi sản phẩm khi hành vi tái hiện và có bằng chứng.
- [Dữ liệu gốc R1](evidence/results.json) · [Kết quả R2](evidence/results-r2.json)

## Kiểm thử mã nguồn

- 46 test Flutter liên quan báo cáo và công việc đạt. `dart format --output=none --set-exit-if-changed` và `git diff --check` đạt. Flutter Web release build thành công.
- `flutter analyze --no-pub --no-fatal-infos` hoàn thành với 29 mục mức info trên toàn module. Phần P1 giữ nguyên dòng deprecation `cacheExtent` đã có.
- Bundle Chrome khớp SHA-256 của bản build từ source cuối. Gallery đã được mở qua Chrome và thử bộ lọc US-31, US-65, Mobile và R2.

<!-- Lịch sử R1 -->

## Hồ sơ gốc R1

# Kết quả POST-MVP-E2E R1

**Bằng chứng bổ sung sau lần chạy này:** [US-31 P0 · FLOW-05 sau khi sửa thứ tự route](US-31-P0-R1/RESULT.md). Kết quả lịch sử bên dưới giữ nguyên.

**Trạng thái PARTIAL.** Có bằng chứng từ ứng dụng thật với frontend, backend và PostgreSQL riêng. Các kiểm tra mở màn hình chỉ xác nhận màn hình đã render. Các luồng chỉ đi qua API hoặc kết hợp API và giao diện giữ nhãn tương ứng.

- Tổng 50 ca ghi nhận · 34 PASS · 15 FAIL · 1 BLOCKED · 0 NOT_RUN.
- Ảnh Chrome thật có liên kết trong báo cáo: 20.
- Theo loại bằng chứng: API + DB: 14, API + DB + Visual QA: 4, API + DB · tệp xuất: 1, E2E: 7, E2E · đối chiếu đọc: 2, Kiểm tra tài liệu: 1, Visual QA · live: 21.
- Mốc source: frontend `9f7afdf`, backend `f75241e`. Backend loopback cổng `18100`, frontend loopback cổng `13100`, PostgreSQL tạm riêng với Flyway đến V43. Bootstrap cần đổi múi giờ JVM cho riêng tiến trình và đặt adapter thông báo `log`. Không dùng cấu hình database nhóm.

## Năm luồng

- **FLOW-01** — Kiểm tra hỗn hợp API + giao diện, chưa hoàn thành toàn bộ trên UI
- **FLOW-02** — Kiểm tra hỗn hợp API + giao diện, chưa hoàn thành toàn bộ trên UI
- **FLOW-03** — Xác minh Quá hạn rồi Hoàn thành bằng báo cáo API, có ảnh UI danh sách nếu đã chụp.
- **FLOW-04** — Hồ sơ, quyền chia sẻ và xem lại từ vai trò thứ hai đã được kiểm tra với API thật và ảnh giao diện.
- **FLOW-05** — Xem trước, nhập và đọc lại báo cáo bằng API. Đường đi UI được ghi riêng.

## Đối chiếu 17 US

| US | Màn hình | Bằng chứng đã có | Nghiệm thu còn cần |
|---|---|---|---|
| US-06 | Đăng ký tham dự | A-SETUP PASS, A-01 PASS, FLOW-01 PASS, FLOW-01-UI FAIL, FLOW-01-UI-R2 FAIL | Danh sách đăng ký và suất ăn; kiểm tra validation ngay trên form. |
| US-07 | Tạo và phân công công việc | B-SETUP PASS, B-01 PASS, FLOW-02 PASS, B-02-FORM PASS, B-02-FORM-R2 PASS, FLOW-02-UI-CREATE FAIL | Paste, Backspace, ký hiệu ₫, hạn chót và người phụ trách. |
| US-20 | Danh mục báo cáo | E-01 PASS, E-02 PASS, E-RESP-Mobile FAIL, E-RESP-Tablet FAIL, E-RESP-Mobile-R2 PASS, E-RESP-Tablet-R2 PASS | Tên báo cáo, phạm vi lựa chọn, quyền và xuất tệp theo loại. |
| US-22 | Hồ sơ cá nhân | C-01 PASS, C-02 FAIL, FLOW-04-CROSS BLOCKED, FLOW-04-CROSS-R2 PASS, C-04-PASSWORD PASS, C-02-RECHECK PASS | Chỉnh thông tin, kiểm tra validation, đổi mật khẩu thử và tải lại. |
| US-25 | Quyền riêng tư | C-01 PASS, C-03 PASS, FLOW-04-CROSS BLOCKED, FLOW-04-CROSS-R2 PASS | Kiểm tra xem trước và dữ liệu có hoặc không xuất hiện khi đổi quyền. |
| US-26 | Thành viên | D-01 PASS, D-04-MEMBER-DETAIL PASS | Thêm, sửa, trường bắt buộc và xác nhận xuất hiện đúng nhánh. |
| US-27 | Tình trạng thành viên | D-01 PASS, D-04-MEMBER-DETAIL PASS | Ngày mất, ngày giỗ âm lịch và lịch sử đóng góp. |
| US-31 | Nhập danh sách | D-01 PASS, D-02 PASS, D-03 FAIL, FLOW-05-IMPORT FAIL, D-03-RECHECK FAIL, FLOW-05-IMPORT-R2 PASS, D-03-RECHECK-R2 FAIL, FLOW-05-UI FAIL | Excel/CSV, dòng lỗi, xác nhận hồ sơ hợp lệ và xuất hiện trong báo cáo. |
| US-41 | Chỉnh sửa và hủy đăng ký | A-SETUP PASS, A-01 PASS, FLOW-01 PASS, FLOW-01-UI FAIL, FLOW-01-UI-R2 FAIL, A-02-CLOSE FAIL, A-02-CLOSE-RETRY PASS | Sửa, hủy, sau khi chốt và kiểm tra quyền đối với đăng ký khác. |
| US-42 | Tổng hợp tham dự | A-SETUP PASS, A-01 PASS, FLOW-01 PASS, FLOW-01-UI FAIL, FLOW-01-UI-R2 FAIL, A-02-CLOSE FAIL, A-02-CLOSE-RETRY PASS, E-EXPORT-CONTENT PASS | Tổng người, gia đình, nhu cầu; lọc theo nhánh và xuất. |
| US-43 | Hạn và sức chứa | A-SETUP PASS, A-01 PASS, FLOW-01 PASS, FLOW-01-UI FAIL, FLOW-01-UI-R2 FAIL, A-02-CLOSE FAIL, A-02-CLOSE-RETRY PASS | Đặt giới hạn, từ chối quá hạn/đủ chỗ và thông báo. |
| US-44 | Nhận hoặc từ chối việc | B-SETUP PASS, B-01 PASS, FLOW-02 PASS, FLOW-02-UI-CREATE FAIL | Nhận, thử từ chối có lý do và kiểm tra trạng thái sau cập nhật. |
| US-45 | Cập nhật và hoàn thành | B-SETUP PASS, B-01 PASS, FLOW-02 PASS, FLOW-03-API FAIL, FLOW-03-API-R2 PASS, FLOW-02-UI-CREATE FAIL | Tiến độ, ghi chú, hoàn thành kể cả quá hạn và tải lại. |
| US-64 | Báo cáo cây gia phả | E-01 PASS, E-03 PASS, E-EXPORT-CONTENT PASS | Toàn cây, một nhánh, xem và in. |
| US-65 | Báo cáo thành viên | E-01 PASS, E-04 PASS, FLOW-05-IMPORT FAIL, FLOW-05-IMPORT-R2 PASS, FLOW-05-UI FAIL | Phân nhóm, số lượng, tình trạng sống/mất và quyền. |
| US-66 | Báo cáo tham dự | A-SETUP PASS, A-01 PASS, E-01 PASS, E-05 PASS, FLOW-01 PASS, FLOW-01-UI FAIL, FLOW-01-UI-R2 FAIL, A-02-CLOSE FAIL, A-02-CLOSE-RETRY PASS, E-CHART-ATTENDANCE FAIL, E-EXPORT-CONTENT PASS | Đối chiếu người và suất ăn, lọc, biểu đồ và xuất. |
| US-67 | Báo cáo tiến độ | B-SETUP PASS, B-01 PASS, E-01 PASS, E-06 PASS, FLOW-02 PASS, FLOW-03-API FAIL, FLOW-03-API-R2 PASS, FLOW-02-UI-CREATE FAIL, E-CHART-TASK FAIL | Trạng thái, người phụ trách, hạn, mức trễ và đối chiếu biểu đồ. |

Cột cuối là checklist nghiệm thu để đối chiếu cùng từng ca. Một hay nhiều ca PASS chỉ xác nhận phần được thực hiện. Xem chi tiết tại [TEST-CASES.md](TEST-CASES.md) và [GALLERY.html](GALLERY.html).

## Giới hạn xác minh

- Đã chạy FE, BE và PostgreSQL thật với seed thử trên máy. Các bước ghi qua API được ghi rõ theo từng ca. Ca mở màn hình hoặc chụp ảnh không chứng minh đã hoàn tất hành vi nghiệp vụ.
- Phần E2E thuần trình duyệt của đăng ký và vòng đời công việc chưa đi hết tất cả các nút. Chưa xác minh riêng người từ chối công việc, biên đúng thời hạn đăng ký, thông báo gửi đi hay trạng thái công việc sau khi sự kiện đã bắt đầu trên giao diện.
- Chưa xác minh toàn bộ tổ hợp vai trò Quản trị viên, Ban tổ chức và Thủ quỹ, lịch sử đóng góp sau khi ghi ngày mất, và bất biến liên quan tài chính.
- Chưa bấm in trên máy in thật. Một workbook xuất đã được mở bằng trình đọc ZIP/XML và đối chiếu các giá trị 4 người, 3 suất mặn, 1 suất chay. Có [XLSX tham dự](evidence/attendance-r1.xlsx) và [PDF gia phả](evidence/genealogy-r1.pdf). Các phép thử ở định dạng khác chưa kiểm kê nội dung từng ô.
- Các ảnh responsive thuộc danh mục báo cáo. Không suy rộng thành không có overflow ở mọi màn hình, kích thước hoặc tổ hợp zoom.
- Điều hướng trực tiếp tới màn nhập thành viên bị chặn ở UI. Kịch bản API vẫn xác minh nhập CSV và đối chiếu báo cáo. Các lần thử trước khi sửa fixture hoặc chiến lược locator được giữ nguyên trong log để truy vết.
- Kết thúc lượt R1 đã xác minh hai cổng phiên thử ngừng lắng nghe và container PostgreSQL gắn nhãn R1 đã được xóa. Hai worktree sản phẩm giữ nguyên mã nguồn.
