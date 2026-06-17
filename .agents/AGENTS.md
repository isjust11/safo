# Safe Folio — Agent Guide

Ứng dụng **Safe Folio** (package: `safo`) là ví giấy tờ cá nhân bảo mật: lưu trữ cục bộ, mã hóa end-to-end, quét tài liệu, sao lưu đám mây ẩn, không server riêng.

## Tài liệu bắt buộc đọc trước khi code

| Thứ tự | File | Mục đích |
|--------|------|----------|
| 1 | [plans/safe-folio-roadmap.md](./plans/safe-folio-roadmap.md) | Tổng quan 8 tuần + tiến độ |
| 2 | **Plan chi tiết phase đang làm** | Rà soát & bổ sung từng phần |
| | [phase-01-security-database.md](./plans/phase-01-security-database.md) | Tuần 1–2 |
| | [phase-02-ui-scanner.md](./plans/phase-02-ui-scanner.md) | Tuần 3–4 |
| | [phase-03-cloud-backup.md](./plans/phase-03-cloud-backup.md) | Tuần 5–6 |
| | [phase-04-monetization-release.md](./plans/phase-04-monetization-release.md) | Tuần 7–8 |
| 3 | [skills/flutter-standard/SKILL.md](./skills/flutter-standard/SKILL.md) | Quy chuẩn code & cấu trúc thư mục |
| 4 | [workflows/flutter-workflow.md](./workflows/flutter-workflow.md) | Quy trình build, test, release |

## Nguyên tắc bất biến (Security-first)

1. **Không lưu PIN thô** — chỉ hash verify + `RecoveryKey` derive on-demand trong RAM.
2. **VaultDataKey** mã hóa local (Isar + files); **RecoveryKey** (từ PIN) mã hóa cloud backup.
3. **Sinh trắc học** chỉ wrap `VaultDataKey` trên thiết bị hiện tại — **không** thay PIN cho khôi phục cloud.
4. **Khóa chỉ trên RAM** khi unlocked; xóa khi lock/background.
5. **Cloud backup** = `AES(RecoveryKey, zip)` — cần **cùng PIN** trên máy mới để restore.
6. **Không thu thập PII** — khai báo Data Safety / App Privacy phù hợp khi phát hành.

## Giai đoạn hiện tại

> Cập nhật dòng này khi hoàn thành từng phase.

**Phase:** `1 — Core Bảo mật & Database` (Tuần 1–2)

## Cấu trúc thư mục mục tiêu

```
lib/
├── core/
│   ├── crypto/          # PBKDF2, AES, key derivation
│   ├── security/        # Secure storage, session key manager
│   └── constants/
├── data/
│   ├── local/           # Isar collections, DAO
│   ├── models/
│   └── repositories/
├── domain/
│   ├── entities/
│   └── repositories/    # abstract interfaces
├── features/
│   ├── auth/            # PIN setup, unlock, lock
│   ├── vault/           # Danh sách & chi tiết giấy tờ
│   ├── scan/            # Document scanner
│   ├── backup/          # Drive / iCloud sync
│   └── subscription/    # RevenueCat
├── ui/
│   ├── theme/           # Dark, glassmorphism
│   └── widgets/
├── di/                  # GetIt injection
└── main.dart
```

## Quy tắc khi Agent implement

- Làm **đúng phase** trong roadmap; không nhảy phase trừ khi user yêu cầu.
- Mỗi PR/feature phải map vào mục checklist trong file **phase tương ứng** (`phase-0X-*.md`).
- Ưu tiên **Cubit + GetIt** cho state; không thêm state management khác.
- Mọi thay đổi liên quan crypto phải có unit test.
- Không commit secret, keystore, hoặc `.env` chứa API key.
