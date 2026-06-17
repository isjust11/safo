# Safe Folio — Roadmap Tổng quan (8 tuần)

> **Mục tiêu:** Ví giấy tờ cá nhân — quét, mã hóa local, sao lưu cloud ẩn, monetization qua subscription.
>
> **Chi tiết từng phase:** xem file riêng bên dưới để rà soát và bổ sung.

---

## Plan chi tiết theo phase

| Phase | Tuần | File | Trọng tâm |
|-------|------|------|-----------|
| **1** | 1–2 | [phase-01-security-database.md](./phase-01-security-database.md) | Isar, PIN, AES, KeySessionManager |
| **2** | 3–4 | [phase-02-ui-scanner.md](./phase-02-ui-scanner.md) | Dark UI, glassmorphism, ML Kit / VisionKit |
| **3** | 5–6 | [phase-03-cloud-backup.md](./phase-03-cloud-backup.md) | Drive appData, iCloud, backup/restore |
| **4** | 7–8 | [phase-04-monetization-release.md](./phase-04-monetization-release.md) | RevenueCat, paywall, store release |

Mỗi file phase gồm:

- Quyết định cần chốt (bảng điền quyết định)
- Tasks chi tiết theo tuần (checkbox `[ ]`)
- Spec kỹ thuật (schema, API, file paths)
- Khối **Ghi chú bổ sung** để bạn điền thêm
- Testing checklist + Sign-off

---

## Tổng quan timeline

```
Tuần 1–2   ████████  Phase 1 — Security & DB
Tuần 3–4           ████████  Phase 2 — UI & Scanner
Tuần 5–6                   ████████  Phase 3 — Cloud
Tuần 7–8                           ████████  Phase 4 — Monetization & Release
```

---

## Kiến trúc luồng dữ liệu

```mermaid
flowchart TD
    subgraph User
        PIN[PIN Input]
        Scan[Document Scan]
    end

    subgraph Security
        PBKDF2[PBKDF2 + Salt]
        SessionKey[Session Key RAM]
        AES[AES-256 File Encrypt]
    end

    subgraph Local
        SecureStore[flutter_secure_storage]
        Isar[(Isar Encrypted DB)]
        Files[.enc files]
    end

    subgraph Cloud
        Drive[Google Drive appData]
        iCloud[iCloud Container]
    end

    PIN --> PBKDF2
    PBKDF2 --> SecureStore
    PBKDF2 --> SessionKey
    SessionKey --> Isar
    Scan --> AES
    AES --> Files
    Files --> Isar
    SessionKey --> Cloud
    Cloud --> Drive
    Cloud --> iCloud
```

---

## Tiến độ tổng hợp

Cập nhật khi hoàn thành từng phase:

| Phase | Trạng thái | Ngày hoàn thành |
|-------|------------|-----------------|
| 1 | `chưa bắt đầu` | |
| 2 | `chưa bắt đầu` | |
| 3 | `chưa bắt đầu` | |
| 4 | `chưa bắt đầu` | |

---

## Rủi ro chung

| Rủi ro | Phase | Mitigation |
|--------|-------|------------|
| Mất PIN = mất dữ liệu | 1, 3 | Cảnh báo onboarding + backup |
| Đổi PIN re-encrypt vault | 1 | Background isolate + progress |
| iOS scanner plugin không ổn | 2 | Spike sớm tuần 4 |
| Cloud không sync | 3 | Manual backup + status UI |
| Store reject encryption | 4 | Export compliance form |

---

## Cách sử dụng

1. Mở file phase đang làm (ví dụ `phase-01-security-database.md`)
2. Điền bảng **Quyết định cần chốt**
3. Bổ sung vào các khối **Ghi chú bổ sung**
4. Đánh dấu `[x]` khi hoàn thành task
5. Sign-off cuối phase → cập nhật bảng tiến độ trên + [AGENTS.md](../AGENTS.md)
