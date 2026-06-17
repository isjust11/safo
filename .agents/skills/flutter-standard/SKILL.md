---
name: Safe Folio Coding Standard
description: Quy chuẩn coding và cấu trúc dự án Flutter cho Safe Folio (safo).
---
# Safe Folio Flutter Coding Standard

Khi phát triển **Safe Folio**, Agent phải tuân thủ roadmap tại `.agents/plans/safe-folio-roadmap.md` và các quy tắc sau.

## 1. Cấu trúc thư mục

```
lib/
├── core/crypto/         # PBKDF2, AES — không import UI
├── core/security/       # KeySessionManager, secure storage
├── data/local/          # Isar, DAO
├── data/repositories/   # Implementation
├── domain/              # Entities, repository interfaces
├── features/{feature}/  # auth, vault, scan, backup, subscription
│   ├── cubit/
│   ├── screens/
│   └── widgets/
├── ui/theme/            # AppTheme, colors, glass decorations
├── ui/widgets/          # Shared widgets
├── di/injection.dart    # GetIt
└── main.dart
```

- Mỗi feature tự chứa cubit + screen; **không** import chéo screen giữa features (dùng router/navigator).
- Logic crypto **chỉ** trong `core/crypto` và `core/security`.

## 2. State management

- `flutter_bloc` — ưu tiên **Cubit**.
- State dùng `equatable`.
- Đăng ký DI qua **GetIt** trong `di/injection.dart`.

## 3. Bảo mật (bắt buộc)

- **Không** `print()` token, PIN, key, plaintext file path sensitive.
- **Không** log derived key hoặc IV.
- Decrypted bytes chỉ giữ trong memory; dispose sau khi widget unmount.
- `KeySessionManager.lock()` khi `AppLifecycleState.paused` (sau timeout cấu hình).
- Mọi file ghi disk qua `FileEncryptionService` — không exception trừ manifest tạm trong isolate.

## 4. UI / Theme

- Dark mode mặc định; màu qua `ui/theme/app_colors.dart`.
- Card giấy tờ: glassmorphism (`BackdropFilter`, border opacity).
- Không hardcode `Color(0x...)` trong screen — dùng theme.
- Hỗ trợ `intl` / `.arb` cho đa ngôn ngữ (vi, en).

## 5. Coding style

- [Effective Dart](https://dart.dev/guides/language/effective-dart/style)
- File: `snake_case.dart`, Class: `PascalCase`, biến/hàm: `camelCase`
- `const` constructor cho widget tĩnh
- `try/catch` cho async; lỗi hiển thị qua Cubit state, không chỉ `debugPrint`

## 6. Testing

- **Bắt buộc** unit test cho: `deriveKey`, encrypt/decrypt round-trip, lock clears session.
- Widget test cho: PIN screen validation, vault empty state.
- Không commit file `.enc` test vào repo — generate trong `setUp`.

## 7. Dependencies

- Chỉ thêm package đã liệt kê trong roadmap phase hiện tại.
- Trước khi thêm package mới: ghi rõ phase và lý do trong PR/commit message.
