# Frontend CI — CI-03/R1

## R2 — approved recovery

CI-03A cho phép formatting-only đúng231paths đã được snapshot/semantic-review; CI-03B chỉ xóa1unused import và sửa1unnecessary null-aware operator trong2test files đã duyệt. Các giới hạn R1 phía dưới được giữ làm lịch sử cho baseline findings; không phải cấm hai approved deltas này. Không thay assertions/fixtures/business behavior/dependencies/config hoặc mở rộng lib/test scope. Snapshot/patch riêng cho formatting và warnings được lưu ở ignored local evidence để tách3commits sau publication approval; chưa stage/commit.

R2 Linux application verification dùng official pinned disposable image, official Git SDK revision, Linux-native source copy có exact hash manifest gồm tracked source +6CI files; không mount home/credentials/socket. Engine revision89c39edfdfae2949f6806e4a315c0c08522238b7 và actual bundled Dart execution được guard kiểm tra. Full locked dependencies/format/analyzer/tests+coverage/Web phải thực chạy trên Linux; không reuse Windows partial coverage. Full-run PASS mới đủ official coverage baseline. Docker Linux evidence khác actual GitHub Ubuntu runtime; CP6 vẫn cần authorization riêng.

Workflow `.github/workflows/ci.yml` được chuẩn bị cho PR vào main, push main và workflow_dispatch. CI-03 chưa được publish hoặc chạy trên GitHub; local evidence không thay thế actual runner verification. Không bật Ruleset hoặc deploy.

## SDK và dependencies

Flutter **3.47.9**, framework **c197ca5199e9ee5661e865596c9c07294dfab51c**, bundled Dart **3.13.7**. Workflow clone official Git tag và kiểm tra exact revision trước bootstrap; không dùng latest, unofficial artifacts hoặc đổi phiên bản khi lỗi môi trường. Không dependency/SDK cache trong rollout này. Linux release archive index404 không tự chứng minh thiếu Linux support: SDK bootstrap dùng official engine artifacts của revision. Actual Linux/GitHub compatibility chỉ ghi PASS khi có evidence thực.

Helper kiểm tra Flutter machine metadata, bundled Dart, rồi `flutter pub get --enforce-lockfile`; SHA256 pubspec.lock phải giữ nguyên. Các bước sau dùng no-pub. Không đọc .env hoặc truyền ambient application credentials/DART_DEFINES/unofficial storage URL. Original business workspace không dùng cho verification.

## Required local commands

```sh
python -B -m unittest discover -s ci/tests -v
python -B ci/frontend-ci.py quality --evidence build/ci03-quality
python -B ci/frontend-ci.py web-build --evidence build/ci03-web
python -B ci/frontend-ci.py export --group quality --evidence build/ci03-quality
python -B ci/frontend-ci.py export --group web-build --evidence build/ci03-web
```

Windows có thể truyền `--flutter <absolute Flutter batch executable>`; SDK được kiểm tra trước khi chạy. Raw diagnostics chỉ ở evidence directory dưới build, không upload. CLI trả nonzero nếu required verification fail. Formatter/analyzer/tests độc lập được tiếp tục trong quality để thu đủ evidence; không continue-on-error hoặc chuyển failure thành PASS.

Formatter chạy `dart format --output=none --set-exit-if-changed lib test`, giữ nguyên mọi source bytes và ghi exact affected files. Analyzer full project dùng `--no-pub --no-fatal-infos --fatal-warnings`: errors/warnings FAIL, infos được đếm/report. Không sửa analysis_options, ignore annotations hoặc exclusions. Baseline failures phải sửa qua delta được duyệt riêng, không mass-format hoặc bỏ required gate trong CI-03/R1.

## Test completeness và coverage

Source discovery tìm toàn bộ test/**/*_test.dart, không dùng manual manifest/fixed count. Full suite một invocation `flutter test --no-pub --coverage --machine` với test-only API define. Helper audit protocol start/allSuites/suite/group/testStart/testDone/done, source paths, unique IDs, completion/result consistency và actual process exit. Loading pseudo-tests/Flutter process metadata không cộng vào executable cases; VM-service authentication URIs không vào artifacts. Missing/zero/incomplete/duplicate/malformed/unknown events FAIL. Suite load failures ghi riêng, không đếm thành executable success hoặc giấu bằng loading status.

Declared skip được report riêng/hash reason, không PASS count. Unexpected skip/hidden cases hoặc zero actually executed cases bị từ chối. Generated test names được hash để tránh publish fixture/PII values; report giữ suite path, source line, result và ID. Actual source/runtime counts có thể tăng theo tests mới, không hardcode baseline 56 suites/329 lexical callsites.

LCOV phải fresh so với invocation, không stale output. Helper kiểm tra source tồn tại dưới lib, line ranges/duplicate records/counters và tổng LF/LH nếu có. Sanitized LCOV chỉ chứa repo-relative source paths và validated line counters. Không lấy trung bình coverage phần trăm, không threshold hoặc external coverage service. Test failure vẫn FAIL dù LCOV hợp lệ; coverage từ incomplete test run phải ghi là partial baseline.

Existing session/role-switch assertions chạy trong full suite. Các widget tests dùng fake repositories/interceptors, gồm file tên e2e, không phải live cross-repository E2E. Dedicated logout/cache-invalidation regression là gap ngoài CI-03; không xác nhận application-wide session/tenant isolation từ suite này.

## Web build và configuration

Web job không chạy trùng full tests. Helper đọc EnvConfig để xác minh API_BASE_URL/nonempty define path; chạy release build với `https://ci-api.invalid/api/v1/`, no-pub. Fresh main.dart.js/index output và test endpoint phải có; default localhost API fallback không được còn trong supported CI bundle. Source/config/lockfile không được sửa; không backend thật, production secrets, Android/iOS build hoặc deploy. Web bundle không upload mặc định; chỉ build summary/hash.

## Gate và artifact safety

Jobs quality và web-build song song; stable frontend-merge-gate dùng always()/exact needs. Chỉ quality=success và web-build=success mới PASS. Failure/cancelled/skipped/missing/malformed/unknown results FAIL; local evaluator tests không chứng minh Ruleset enforcement hoặc GitHub cancellation behavior.

contents:read, checkout persist-credentials:false, full verified action SHA pins, timeouts/concurrency và không pull_request_target. SDK/dependency cache disabled. Không production credentials/env dumps. Upload allowlist chỉ sdk/dependency/formatter/analyzer/test inventory summaries, validated coverage và build summary; raw logs/events/errors/stacks/absolute paths/PII/JWT/token/private keys không upload. Artifact export scan trước copy, session freshness checks, retention7 ngày; audit success không đổi upstream failure. Helpers không phải sandbox chống arbitrary malicious test code; không dùng dữ liệu thật trong fixtures.

## Scope và rollout

Checkpoint local 30/11/2026: official tag/revision đã bootstrap và thực chạy Flutter3.47.9/Dart3.13.7 trong Docker Linux x64, exit0. Đây là SDK execution proof, không phải application test/build hoặc GitHub Ubuntu runtime proof. Windows full baseline còn formatting/analyzer/test-loader failures, nên CI-03/R1 PARTIAL; xem Local Project Memory report để biết exact evidence/delta. Không đổi SDK hoặc nới required gates.

CI-03/R1 không sửa lib, Dart assertions/fixtures, pubspec/lock, .gitignore hoặc platform config. Formatting baseline correction CI-03A/analyzer source correction cần delta riêng. Local blockers giữ PARTIAL; actual GitHub runtime NOT_RUN tới authorization publication/CP6. Không stage/commit/push/PR/merge/settings trong R1. CI-01/CI-02A/CI-02 ACCEPTED, US-26-AC04 PARTIAL giữ nguyên; API-01/CI-04–06/Security Hardening riêng.
