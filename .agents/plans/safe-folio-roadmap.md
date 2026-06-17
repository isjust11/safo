# Safe Folio — Roadmap 8 Tuần

> **Mục tiêu:** Ví giấy tờ cá nhân — quét, mã hóa local, sao lưu cloud ẩn, monetization qua subscription.
>
> **Stack chính:** Flutter · Isar · flutter_secure_storage · encrypt · google_mlkit_document_scanner · RevenueCat

---

## Tổng quan 4 giai đoạn

| Giai đoạn | Tuần | Trọng tâm | Deliverable chính |
|-----------|------|-----------|-------------------|
| **1** | 1–2 | Core bảo mật & DB | PIN, mã hóa file/DB, vault CRUD cơ bản |
| **2** | 3–4 | UI/UX & Scanner | Dark UI, glassmorphism, quét CCCD/Giấy tờ |
| **3** | 5–6 | Cloud ẩn | Backup/restore Drive (Android) + iCloud (iOS) |
| **4** | 7–8 | Monetization & Release | RevenueCat, free tier, store listing |

---

## Giai đoạn 1: Core Bảo mật & Database (Tuần 1–2)

### 1.1 Database — Isar

- [ ] Thêm dependencies: `isar`, `isar_flutter_libs`, `isar_generator`, `build_runner`
- [ ] Định nghĩa collections:
  - `DocumentEntity` — id, title, type (cccd, license, other), createdAt, updatedAt, thumbnailPath, encryptedFilePath, metadataJson
  - `AppSettingsEntity` — biometricEnabled, lastBackupAt, ...
- [ ] Mở Isar với `encryptionKey` (32 bytes) từ `KeySessionManager`
- [ ] Repository pattern: `DocumentRepository` / `DocumentRepositoryImpl`

### 1.2 Key Management

- [ ] `flutter_secure_storage` — lưu:
  - `pin_hash` (PBKDF2 output, base64)
  - `pin_salt` (random 16+ bytes)
  - `vault_initialized` flag
- [ ] `KeySessionManager` (singleton):
  - `deriveKey(pin, salt)` → PBKDF2-HMAC-SHA256, iterations ≥ 100_000, output 32 bytes
  - `unlock(pin)` → derive key, mở Isar, set `_sessionKey` in memory
  - `lock()` → đóng Isar, zeroize `_sessionKey`
  - Auto-lock khi app `paused` / `detached` (configurable timeout)
- [ ] **Không** persist derived key xuống disk

### 1.3 Mã hóa File

- [ ] Package `encrypt` — AES-256-CBC hoặc AES-256-GCM (ưu tiên GCM nếu wrapper hỗ trợ)
- [ ] `FileEncryptionService`:
  - `encryptFile(bytes, sessionKey)` → ghi vào `documents/vault/{uuid}.enc`
  - `decryptFile(path, sessionKey)` → bytes (chỉ khi unlocked)
- [ ] IV random per file, lưu prefix/header cùng file hoặc metadata Isar

### 1.4 Auth Flow (PIN)

- [ ] Màn **Setup PIN** (lần đầu): nhập + xác nhận PIN (6 số)
- [ ] Màn **Unlock**: nhập PIN, rate-limit sau N lần sai
- [ ] Màn **Đổi PIN**: verify PIN cũ → re-encrypt vault với key mới (background isolate)
- [ ] Route guard: mọi màn vault yêu cầu `KeySessionManager.isUnlocked`

### 1.5 Definition of Done — Phase 1

- [ ] Tạo/sửa/xóa document metadata trong Isar encrypted
- [ ] Lưu file ảnh test đã mã hóa, đọc lại được sau unlock
- [ ] Lock app → không đọc được DB/file
- [ ] Unit test: PBKDF2 derive, AES round-trip, wrong PIN fails

### Packages (Phase 1)

```yaml
dependencies:
  isar: ^3.1.0
  isar_flutter_libs: ^3.1.0
  flutter_secure_storage: ^9.2.4
  encrypt: ^5.0.3
  crypto: ^3.0.6
  path_provider: ^2.1.5
  get_it: ^8.0.3
  flutter_bloc: ^9.1.0
  equatable: ^2.0.7

dev_dependencies:
  isar_generator: ^3.1.0
  build_runner: ^2.4.15
```

---

## Giai đoạn 2: UI/UX & Bộ Quét Tài liệu (Tuần 3–4)

### 2.1 Design System

- [ ] **Dark mode mặc định** — palette: nền `#0D0D12`, surface glass `rgba(255,255,255,0.06)`, accent xanh/emerald hoặc vàng gold (cảm giác vault ngân hàng)
- [ ] **Glassmorphism card** — `BackdropFilter` + border gradient mỏng
- [ ] Card mẫu theo loại giấy tờ:
  - CCCD — tỉ lệ ~1.586:1, icon chip, họ tên blur preview
  - Bằng lái — landscape mini
  - Khác — generic folder card
- [ ] Typography: 1 font display + 1 body (Inter / SF Pro system)
- [ ] Animation: hero transition vault → detail, haptic on scan success

### 2.2 Màn hình chính

- [ ] **Home / Vault** — grid 2 cột card giấy tờ + FAB quét
- [ ] **Document Detail** — xem ảnh/PDF đã giải mã in-memory, share disabled mặc định
- [ ] **Settings** — đổi PIN, auto-lock, biometric (phase sau), backup status placeholder
- [ ] Empty state + onboarding 3 slide (bảo mật, quét, cloud)

### 2.3 Document Scanner

**Android**

- [ ] `google_mlkit_document_scanner` — UI scan native Google, auto edge detect, filter flatten
- [ ] Pipeline: scan result → encrypt → save Isar + file

**iOS**

- [ ] VisionKit qua plugin (ví dụ `cunning_document_scanner`, `flutter_doc_scanner`, hoặc platform channel VNDocumentCameraViewController)
- [ ] Unified interface `DocumentScannerService` — abstract + impl per platform

### 2.4 PDF hỗ trợ (optional trong phase 2)

- [ ] Import PDF từ file picker → encrypt như ảnh
- [ ] Preview: `pdfx` hoặc `syncfusion_flutter_pdfviewer` (evaluate license)

### 2.5 Definition of Done — Phase 2

- [ ] Quét CCCD trên thiết bị thật Android + iOS
- [ ] Card hiển thị thumbnail (decrypt on-the-fly, cache memory ngắn hạn)
- [ ] UI dark + glassmorphism nhất quán toàn app
- [ ] Widget test: vault grid, empty state

### Packages (Phase 2)

```yaml
dependencies:
  google_mlkit_document_scanner: ^0.2.0
  image: ^4.5.4
  file_picker: ^8.1.7
  # iOS scanner — chọn 1 plugin sau spike
```

---

## Giai đoạn 3: Tích hợp Đám mây ẩn (Tuần 5–6)

### 3.1 Chiến lược backup

- [ ] **Không server riêng** — chỉ blob encrypted upload
- [ ] Format backup: `safefolio_backup_{version}_{timestamp}.zip` chứa:
  - `vault.isar` (encrypted DB export) HOẶC export JSON metadata + files `.enc`
  - `manifest.json` — version, deviceId hash, file count, checksum
- [ ] Toàn bộ zip **AES encrypt lần nữa** với key derived từ PIN (hoặc subkey backup)

### 3.2 Android — Google Drive `appDataFolder`

- [ ] `google_sign_in` scope: `https://www.googleapis.com/auth/drive.appdata`
- [ ] `googleapis` — upload/download/delete trong appDataFolder
- [ ] UI: nút Backup now, Restore, last backup time
- [ ] Background: `workmanager` cho auto-backup (premium)

### 3.3 iOS — iCloud Documents

- [ ] Bật iCloud capability + CloudDocuments trên Apple Developer
- [ ] `icloud_storage` hoặc platform channel — upload vào container `iCloud.com.{bundle}.documents`
- [ ] Kiểm tra `NSUbiquitousContainers` trong entitlements

### 3.4 Conflict & restore

- [ ] Restore = hỏi ghi đè local hay merge (v1: replace local)
- [ ] Verify checksum manifest trước khi import
- [ ] Sau restore: yêu cầu nhập PIN để derive key

### 3.5 Definition of Done — Phase 3

- [ ] Backup + restore thành công trên Android (Drive appData)
- [ ] Backup + restore thành công trên iOS (iCloud)
- [ ] File trên cloud không đọc được nếu không có PIN app
- [ ] Integration test: backup → xóa local → restore

### Packages (Phase 3)

```yaml
dependencies:
  google_sign_in: ^6.2.2
  googleapis: ^14.0.0
  icloud_storage: ^2.2.0
  archive: ^4.0.4
  workmanager: ^0.5.2
```

---

## Giai đoạn 4: Gói trả phí & Phát hành (Tuần 7–8)

### 4.1 RevenueCat

- [ ] Tích hợp `purchases_flutter`
- [ ] Products:
  - **Free:** tối đa 3 giấy tờ, offline only, không auto-backup
  - **Annual:** ~149.000₫/năm — unlimited docs + cloud backup
  - **Lifetime:** ~399.000₫ — mua đứt
- [ ] `SubscriptionService` — check entitlement `premium`
- [ ] Paywall UI — so sánh gói, restore purchases
- [ ] Gate: thêm doc thứ 4, auto-backup, multi-device restore

### 4.2 Biometric (nice-to-have phase 4)

- [ ] `local_auth` — Face ID / fingerprint thay PIN unlock session (không thay PIN storage)

### 4.3 Store compliance

**Google Play — Data Safety**

- [ ] Khai báo: không thu thập dữ liệu cá nhân gửi về server dev
- [ ] Dữ liệu xử lý local + user's own cloud account
- [ ] Không bán/chia sẻ dữ liệu

**App Store Connect — Privacy Nutrition Labels**

- [ ] Data Not Collected (hoặc chỉ data linked to user on device)
- [ ] Mô tả encryption export compliance nếu cần

### 4.4 Release checklist

- [ ] App icon + splash (vault/shield motif)
- [ ] Screenshots: vault grid, scan flow, paywall
- [ ] Privacy Policy URL (hosted)
- [ ] `flutter build appbundle` + TestFlight / Internal testing
- [ ] ProGuard/R8 rules cho release Android
- [ ] iOS: Keychain access groups, iCloud entitlements review

### 4.5 Definition of Done — Phase 4

- [ ] Sandbox purchase flow hoạt động iOS + Android
- [ ] Free tier giới hạn 3 docs enforced
- [ ] Store listings submitted (hoặc ready for review)

### Packages (Phase 4)

```yaml
dependencies:
  purchases_flutter: ^8.6.0
  local_auth: ^2.3.0
  url_launcher: ^6.3.1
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

## Thứ tự implement đề xuất (sprint)

### Tuần 1
1. Project structure + GetIt + theme skeleton
2. PBKDF2 + secure storage + KeySessionManager
3. Isar setup + encryptionKey

### Tuần 2
4. FileEncryptionService + Document CRUD
5. PIN setup / unlock / lock screens
6. Unit tests crypto layer

### Tuần 3
7. Design system + vault home UI
8. Document cards glassmorphism

### Tuần 4
9. ML Kit scanner Android
10. iOS scanner integration
11. Detail view + import flow

### Tuần 5
12. Backup format + zip encrypt
13. Google Drive appData integration

### Tuần 6
14. iCloud backup
15. Restore flow + settings UI

### Tuần 7
16. RevenueCat + paywall
17. Free tier limits

### Tuần 8
18. Store assets + privacy docs
19. QA + release builds

---

## Rủi ro & lưu ý

| Rủi ro | Giảm thiểu |
|--------|------------|
| Mất PIN = mất dữ liệu | Cảnh báo rõ trong onboarding; optional recovery phrase (future) |
| Đổi PIN phải re-encrypt toàn vault | Chạy background với progress UI |
| iCloud/Drive không đồng bộ | Manual backup button + last sync status |
| ML Kit không có trên mọi device | Fallback camera + crop thủ công |
| RevenueCat region VN | Kiểm tra pricing tier App Store Connect VN |

---

## Cập nhật tiến độ

Khi hoàn thành mục checklist, đánh dấu `[x]` và cập nhật phase trong [AGENTS.md](../AGENTS.md).
