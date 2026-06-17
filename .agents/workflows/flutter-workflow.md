---
description: Safe Folio Flutter Workflow — quy trình phát triển, bảo mật, build và release.
---
# Safe Folio Flutter Workflow

## Trước khi code

1. Đọc [AGENTS.md](../AGENTS.md) — xác nhận **phase hiện tại**.
2. Mở **plan chi tiết phase** tương ứng trong `plans/phase-0X-*.md`.
3. Đọc checklist tổng quan trong [safe-folio-roadmap.md](../plans/safe-folio-roadmap.md).
4. Tuân thủ [flutter-standard SKILL](../skills/flutter-standard/SKILL.md).

## 1. Chuẩn bị môi trường

```bash
flutter pub get
```

Sau khi thêm/chỉnh Isar models:

```bash
dart run build_runner build --delete-conflicting-outputs
```

## 2. Phân tích mã nguồn

```bash
flutter analyze
```

Không merge nếu còn error. Crypto/security files: review thủ công thêm.

## 3. Kiểm thử

```bash
# Toàn bộ
flutter test

# Chỉ crypto (khi có)
flutter test test/core/crypto/
```

Phase 1+: bắt buộc test pass trước khi chuyển phase.

## 4. Chạy app

```bash
flutter run
```

- Test PIN/unlock trên **thiết bị thật** (secure storage không đầy đủ trên simulator một số case).
- Phase 2+: test scanner trên device thật.

## 5. Build release

```bash
# Android
flutter build appbundle --release

# iOS
flutter build ipa --release
```

### Checklist trước release (Phase 4)

- [ ] Không debug log sensitive
- [ ] ProGuard/R8 (Android) — giữ rules cho Google Sign-In, ML Kit
- [ ] iOS entitlements: Keychain, iCloud (nếu phase 3+)
- [ ] RevenueCat API keys qua `--dart-define` hoặc flavor, không hardcode

## 6. Cloud & Store (Phase 3–4)

**Android Drive**

- OAuth client ID (Android) trong Google Cloud Console
- SHA-1 debug + release keystore đăng ký

**iOS iCloud**

- Capability bật trên Xcode + Developer Portal
- Bundle ID khớp container

**RevenueCat**

- Products tạo trên App Store Connect / Play Console trước
- Entitlement `premium` map đúng product IDs

## 7. Cập nhật tiến độ

Sau khi hoàn thành task:

1. Đánh dấu `[x]` trong file `phase-0X-*.md` tương ứng
2. Cập nhật bảng **Tiến độ tổng hợp** trong `safe-folio-roadmap.md`
3. Cập nhật **Phase** trong `AGENTS.md`
