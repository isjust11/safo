# Phase 3 — Tích hợp Đám mây ẩn

| | |
|---|---|
| **Thời gian** | Tuần 5–6 |
| **Trạng thái** | `chưa bắt đầu` |
| **Phụ thuộc** | Phase 1 (encrypt) + Phase 2 (document flow) |
| **Chặn phase tiếp** | Phase 4 gate backup behind premium |

---

## Mục tiêu

Sao lưu và khôi phục vault lên cloud ẩn (Google Drive appData / iCloud). Backup mã hóa bằng **`RecoveryKey` (từ PIN)** theo [kiến trúc Phase 1](./phase-01-security-database.md#kiến-trúc-khóa-phân-tầng-quan-trọng).

## Deliverable cuối phase

- [ ] Backup thủ công thành công Android + iOS
- [ ] Restore sau khi xóa local data
- [ ] File trên cloud không đọc được nếu không có **PIN** (RecoveryKey)
- [ ] Restore trên máy mới: đăng nhập cloud → nhập PIN → vault khôi phục → setup lại biometric
- [ ] UI backup status trong Settings

---

## Quyết định cần chốt

| # | Câu hỏi | Đề xuất | Quyết định của bạn |
|---|---------|---------|-------------------|
| D1 | Backup format version | `v1` | |
| D2 | Tên file backup | `safefolio_backup_v1_{timestamp}.enc` | |
| D3 | Auto-backup | Manual phase 3; auto phase 4 premium | |
| D4 | Conflict strategy v1 | Replace local khi restore | |
| D5 | Giữ bao nhiêu bản backup | 3 bản gần nhất | |
| D6 | Bundle ID iOS (iCloud) | `com.xxx.safo` ← điền | |

---

## Kiến trúc Backup

```mermaid
sequenceDiagram
    participant App
    participant BackupService
    participant ZipBuilder
    participant CloudProvider

    App->>BackupService: backupNow()
    BackupService->>ZipBuilder: collect .enc files + manifest.json
    ZipBuilder->>BackupService: zip bytes
    BackupService->>BackupService: AES encrypt zip (RecoveryKey từ PIN)
    BackupService->>CloudProvider: upload .enc blob
    CloudProvider-->>App: success + timestamp
```

### Cấu trúc zip (trước khi encrypt lần 2)

```
backup.enc = AES-GCM(RecoveryKey, zip_bytes)

zip/
├── manifest.json
│   ├── version: 1
│   ├── recovery_salt: base64       ← derive RecoveryKey trên máy mới
│   ├── kdf_iterations: 100000
│   ├── wrapped_vdk: base64         ← AES-GCM(RecoveryKey, VaultDataKey)
│   ├── checksumSha256: "..."
│   └── documents.json
└── files/
    └── {uuid}.enc                ← mã hóa bằng VaultDataKey (giữ nguyên từ local)
```

> Spec đầy đủ định nghĩa ở [Phase 1 — Cấu trúc backup blob](./phase-01-security-database.md#cấu-trúc-backup-blob-chuẩn-bị-phase-1-dùng-phase-3)

**Ghi chú chỉnh sửa format:**

```
```

---

## Tuần 5 — Backup Engine & Google Drive

### 5.1 Backup Core Services

**File:**

```
lib/features/backup/
├── domain/backup_repository.dart
├── domain/cloud_storage_provider.dart
├── data/backup_bundle_builder.dart
├── data/backup_bundle_restorer.dart
├── data/backup_encryption_service.dart
└── cubit/backup_cubit.dart
```

**Tasks:**

- [ ] **5.1.1** `BackupBundleBuilder.build()` → encrypted zip bytes
- [ ] **5.1.2** `BackupBundleRestorer.restore(bytes)` → validate manifest → import Isar + files
- [ ] **5.1.3** SHA-256 checksum toàn zip trước encrypt
- [ ] **5.1.4** Require `KeySessionManager.isUnlocked` trước backup/restore
- [ ] **5.1.5** Progress stream: `0.0` → `1.0` (build, upload, restore steps)

**Acceptance:**

- [ ] Backup → xóa local → restore → documents hiện lại
- [ ] Sai checksum → restore fail gracefully

**Ghi chú bổ sung:**

```
```

---

### 5.2 Cloud Provider Abstraction

```dart
abstract class CloudStorageProvider {
  Future<bool> isAvailable();
  Future<void> upload(String remoteName, Uint8List data);
  Future<Uint8List?> downloadLatest();
  Future<List<BackupMetadata>> listBackups();
  Future<void> deleteBackup(String remoteName);
}
```

**Tasks:**

- [ ] **5.2.1** Interface + models `BackupMetadata(name, size, createdAt)`
- [ ] **5.2.2** Factory: `CloudStorageProvider.forPlatform()`

---

### 5.3 Android — Google Drive appDataFolder

**Scope OAuth:** `https://www.googleapis.com/auth/drive.appdata`

**Tasks:**

- [ ] **5.3.1** Google Cloud Console — OAuth client Android (SHA-1 debug + release)
- [ ] **5.3.2** `google_sign_in` — sign in silent + interactive
- [ ] **5.3.3** `googleapis` Drive v3 — `files.create` với `appDataFolder`
- [ ] **5.3.4** `GoogleDriveCloudProvider` implements interface
- [ ] **5.3.5** List/delete old backups (giữ 3 bản)
- [ ] **5.3.6** Handle token expired → re-auth prompt

**Cấu hình (điền):**

```
Google Cloud Project ID:
OAuth Client ID Android:
Package name:
SHA-1 release:
```

**Acceptance:**

- [ ] File backup **không** hiện trong Drive UI thường của user (appData hidden)
- [ ] Đăng xuất Google → backup unavailable, app vẫn dùng offline

**Ghi chú bổ sung:**

```
```

---

## Tuần 6 — iCloud & Settings UI

### 6.1 iOS — iCloud Documents

**Tasks:**

- [ ] **6.1.1** Apple Developer — bật iCloud + CloudDocuments capability
- [ ] **6.1.2** Xcode entitlements: `com.apple.developer.icloud-container-identifiers`
- [ ] **6.1.3** `ICloudCloudProvider` — upload/download qua `icloud_storage` hoặc platform channel
- [ ] **6.1.4** Container: `iCloud.$(CFBundleIdentifier)`
- [ ] **6.1.5** Handle user chưa đăng nhập iCloud → show hướng dẫn Settings

**Cấu hình (điền):**

```
Bundle ID:
iCloud Container ID:
Team ID:
```

**Acceptance:**

- [ ] Backup file trong iCloud container, không public
- [ ] Test restore trên device iOS thứ 2 (cùng Apple ID)

**Ghi chú bổ sung:**

```
```

---

### 6.2 Backup Settings UI

**Màn hình:** `/settings/backup`

| Thành phần | Mô tả |
|------------|-------|
| Trạng thái | "Đã sao lưu 2 giờ trước" / "Chưa sao lưu" |
| Nút | **Sao lưu ngay** |
| Nút | **Khôi phục** (confirm dialog cảnh báo ghi đè) |
| Account | Google account email / iCloud status |
| Lịch sử | 3 backup gần nhất (tên + ngày) |

**Tasks:**

- [ ] **6.2.1** `BackupCubit` states: `idle`, `backingUp`, `restoring`, `error`, `success`
- [ ] **6.2.2** Progress indicator + cancel (nếu có thể)
- [ ] **6.2.3** Lưu `lastBackupAt` vào `AppSettingsEntity`
- [ ] **6.2.4** Cảnh báo: "Mất PIN = không mở được backup"

**Ghi chú copy UI:**

```
```

---

### 6.3 Restore Flow Chi tiết

**Steps:**

1. User tap Khôi phục
2. Dialog: "Dữ liệu hiện tại sẽ bị thay thế. Tiếp tục?"
3. Download latest backup từ cloud
4. User nhập **PIN** → derive `RecoveryKey` (dùng `recovery_salt` từ manifest)
5. Decrypt `backup.enc` → unwrap `VaultDataKey`
6. Import documents + files `.enc`
7. Lưu credentials local + prompt **setup lại biometric** trên máy mới
8. Success → vault home

**Tasks:**

- [ ] **6.3.1** Implement flow trên
- [ ] **6.3.2** Rollback nếu import fail giữa chừng (giữ backup local temp)
- [ ] **6.3.3** Integration test script (manual checklist)

**Ghi chú bổ sung:**

```
```

---

### 6.4 Auto-backup placeholder (cho Phase 4)

- [ ] **6.4.1** Thêm `workmanager` dependency
- [ ] **6.4.2** Stub `AutoBackupScheduler` — implement đầy đủ khi có premium gate

---

## Testing checklist Phase 3

| Test | Pass |
|------|------|
| Unit: BackupBundleBuilder checksum | [ ] |
| Unit: manifest version mismatch reject | [ ] |
| Manual: Android backup → uninstall → reinstall → restore | [ ] |
| Manual: iOS backup → restore | [ ] |
| Manual: Wrong PIN cannot decrypt backup blob | [ ] |
| Manual: No Google account → graceful error | [ ] |

---

## Packages Phase 3

```yaml
dependencies:
  google_sign_in: ^6.2.2
  googleapis: ^14.0.0
  extension_google_sign_in_as_googleapis_auth: ^2.0.12
  icloud_storage: ^2.2.0
  archive: ^4.0.4
  workmanager: ^0.5.2
```

---

## Rủi ro Phase 3

| Rủi ro | Mitigation |
|--------|------------|
| User mất PIN → backup vô dụng | Cảnh báo rõ trước backup |
| iCloud quota full | Catch error + hướng dẫn |
| Google revoke token | Re-auth flow |
| Backup file lớn timeout | Chunk upload (future) / compress trước |
| Restore corrupt giữa chừng | Transaction + temp dir |

---

## Sign-off Phase 3

- [ ] E2E backup/restore Android
- [ ] E2E backup/restore iOS
- [ ] Security review: cloud blob encrypted
- [ ] Cập nhật roadmap + AGENTS.md → Phase 4

**Ngày hoàn thành dự kiến:** _______________

**Ghi chú tổng phase:**

```
```
