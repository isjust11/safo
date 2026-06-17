# Phase 1 — Core Bảo mật & Database

| | |
|---|---|
| **Thời gian** | Tuần 1–2 |
| **Trạng thái** | `hoàn thành` |
| **Phụ thuộc** | Không (phase đầu tiên) |
| **Chặn phase tiếp** | Phase 2 cần vault CRUD + unlock flow hoạt động |

---

## Mục tiêu

Xây nền móng bảo mật với **kiến trúc khóa phân tầng**: PIN làm khóa khôi phục portable (cloud), sinh trắc học làm lớp mở khóa nhanh trên thiết bị hiện tại, database Isar + file AES-256, CRUD giấy tờ cơ bản.

## Deliverable cuối phase

- [x] User setup PIN + bật sinh trắc học → unlock nhanh bằng Face ID / vân tay
- [x] Unlock bằng PIN vẫn hoạt động (fallback)
- [x] File lưu dạng `.enc`, metadata trong Isar encrypted bằng `VaultDataKey` (field-level — Isar 3.1 OSS không có `encryptionKey`)
- [x] Export được `recovery_blob` (format phase 3 dùng cho cloud) — decrypt được bằng PIN trên máy mới
- [x] Lock app → không truy cập được dữ liệu
- [x] Unit test crypto + key hierarchy pass

---

## Kiến trúc khóa phân tầng (quan trọng)

### Vì sao không dùng sinh trắc học làm khóa cloud?

| | Sinh trắc học | PIN / Recovery phrase |
|---|---------------|----------------------|
| Lưu ở đâu | Secure Enclave / TEE — **chỉ máy hiện tại** | User nhớ / nhập lại |
| Sau cài lại app | **Không dùng được** | **Dùng được** |
| Gỡ cài đặt | Mất hết | Cloud backup + PIN → restore |
| Vai trò | Mở khóa nhanh hàng ngày | Khóa khôi phục xuyên thiết bị |

> **Kết luận thiết kế:** Sinh trắc học **không** mã hóa backup cloud trực tiếp. Nó **bọc (wrap)** `VaultDataKey` trong Keychain/Keystore của máy. Cloud backup được mã hóa bằng **`RecoveryKey` dẫn xuất từ PIN** — cùng PIN trên máy mới sẽ giải mã được backup từ Drive/iCloud.

### Ba lớp khóa

```
┌─────────────────────────────────────────────────────────────┐
│  Lớp 1 — RecoveryKey (portable, từ PIN)                     │
│  PBKDF2(PIN + recovery_salt) → 32 bytes                     │
│  • Mã hóa blob backup trên Google Drive / iCloud            │
│  • Bọc VaultDataKey khi export lên cloud                    │
│  • recovery_salt lưu trong manifest backup (public OK)        │
└─────────────────────────────────────────────────────────────┘
                            │
                            ▼
┌─────────────────────────────────────────────────────────────┐
│  Lớp 2 — VaultDataKey (VDK, random 32 bytes)                │
│  • Mã hóa Isar DB (encryptionKey)                           │
│  • Mã hóa mọi file .enc local                               │
│  • Sinh 1 lần lúc setup vault, không đổi khi đổi PIN*       │
└─────────────────────────────────────────────────────────────┘
                            │
                            ▼
┌─────────────────────────────────────────────────────────────┐
│  Lớp 3 — Biometric wrap (chỉ thiết bị hiện tại)              │
│  VDK bọc bởi Android Keystore / iOS Keychain + biometry     │
│  • Face ID / vân tay → unwrap VDK → mở vault (không cần PIN) │
│  • Gỡ app / máy mới → lớp này mất → dùng PIN + cloud        │
└─────────────────────────────────────────────────────────────┘
```

\* Đổi PIN = đổi RecoveryKey + re-wrap VDK, **không** cần re-encrypt toàn bộ file (VDK giữ nguyên).

### Luồng Setup (lần đầu)

```mermaid
sequenceDiagram
    participant User
    participant App
    participant SecureStore
    participant BiometricKS

    User->>App: Nhập PIN (6 số)
    User->>App: Bật sinh trắc học
    App->>App: recovery_salt = random(16)
    App->>App: RecoveryKey = PBKDF2(PIN, recovery_salt)
    App->>App: VaultDataKey = random(32)
    App->>SecureStore: pin_hash, recovery_salt, wrapped_vdk_by_recovery
    App->>BiometricKS: wrap(VaultDataKey) với biometric
    App->>App: Mở Isar(VaultDataKey)
```

### Luồng Unlock hàng ngày (cùng máy)

```mermaid
flowchart LR
    A[Mở app] --> B{Sinh trắc học bật?}
    B -->|Có| C[Face ID / vân tay]
    C -->|OK| D[Unwrap VDK từ Keystore]
    D --> E[Mở vault]
    B -->|Không / fail| F[Nhập PIN]
    F --> G[RecoveryKey từ PIN]
    G --> H[Unwrap VDK]
    H --> E
```

### Luồng Khôi phục sau mất máy / cài lại (Phase 3)

```mermaid
sequenceDiagram
    participant User
    participant NewPhone
    participant Cloud

    User->>NewPhone: Cài Safe Folio
    User->>Cloud: Đăng nhập Google / iCloud
    Cloud-->>NewPhone: Tải backup.enc
    User->>NewPhone: Nhập PIN (cùng PIN cũ)
    NewPhone->>NewPhone: RecoveryKey = PBKDF2(PIN, salt từ manifest)
    NewPhone->>NewPhone: Giải mã backup → VaultDataKey + files
    NewPhone->>NewPhone: Setup lại biometric wrap
    NewPhone->>User: Vault restored
```

### Cấu trúc backup blob (chuẩn bị Phase 1, dùng Phase 3)

```
backup.enc = AES-GCM(RecoveryKey, zip_bytes)

zip/
├── manifest.json
│   ├── version: 1
│   ├── recovery_salt: base64      ← cần để derive RecoveryKey trên máy mới
│   ├── kdf_iterations: 100000
│   ├── wrapped_vdk: base64        ← AES-GCM(RecoveryKey, VaultDataKey)
│   └── documents.json
└── files/
    └── {uuid}.enc                 ← đã mã hóa bằng VaultDataKey
```

---

## Quyết định cần chốt (điền / bổ sung)

| # | Câu hỏi | Đề xuất | Quyết định của bạn |
|---|---------|---------|-------------------|
| D1 | Độ dài PIN | 6 số | 4 số |
| D2 | PBKDF2 iterations | 100_000 |  |
| D3 | AES mode | AES-256-GCM | |
| D4 | Auto-lock timeout | 60 giây sau background | |
| D5 | Số lần nhập PIN sai | 5 lần → chờ 30s | |
| D6 | Bật sinh trắc học lúc setup | Bắt buộc gợi ý, có thể Skip | |
| D7 | Recovery phrase (12 từ) khi quên PIN | Phase 1 optional / Phase 3 | |
| D8 | Đổi PIN | Re-wrap VDK, không re-encrypt files | |
| D9 | Tên khóa trong code | `RecoveryKey`, `VaultDataKey` |  VaultDataKey |

---

## Tuần 1 — Nền tảng & Crypto

### 1.1 Khởi tạo cấu trúc project

**File / thư mục tạo mới:**

```
lib/
├── core/constants/app_constants.dart
├── core/crypto/pbkdf2_service.dart
├── core/crypto/aes_service.dart
├── core/crypto/key_hierarchy.dart          # RecoveryKey, VaultDataKey, wrap/unwrap
├── core/security/key_session_manager.dart
├── core/security/secure_storage_service.dart
├── core/security/biometric_key_service.dart  # wrap VDK với Face ID / vân tay
├── core/security/recovery_export_service.dart # tạo backup blob (stub → phase 3)
├── di/injection.dart
├── app.dart
└── main.dart
```

**Tasks:**

- [ ] **1.1.1** Tạo cấu trúc thư mục theo [AGENTS.md](../AGENTS.md)
- [ ] **1.1.2** Thêm dependencies Phase 1 vào `pubspec.yaml` (xem cuối file)
- [ ] **1.1.3** Cấu hình `get_it` — đăng ký singleton services
- [ ] **1.1.4** `App` widget + `MaterialApp` dark theme tối thiểu (placeholder)
- [ ] **1.1.5** Router cơ bản: `/setup-pin`, `/unlock`, `/vault` (go_router hoặc Navigator 2.0)

**Ghi chú bổ sung:**

```
<!-- Viết ghi chú của bạn tại đây -->
```

---

### 1.2 Secure Storage

**Service:** `SecureStorageService`

| Key | Kiểu | Mô tả |
|-----|------|-------|
| `pin_hash` | String (base64) | Verify PIN (không dùng làm encryption key trực tiếp) |
| `recovery_salt` | String (base64) | Salt cho RecoveryKey — **cũng embed trong cloud manifest** |
| `wrapped_vdk_recovery` | String (base64) | `AES-GCM(RecoveryKey, VaultDataKey)` — unwrap khi nhập PIN |
| `vault_initialized` | String `"true"` | Đã setup vault |
| `biometric_enabled` | String `"true"` | User đã bật sinh trắc học |

> **VaultDataKey** sau khi unwrap chỉ giữ trong RAM (`KeySessionManager`). **Không** lưu VDK plaintext xuống disk.

**Tasks:**

- [ ] **1.2.1** Wrap `FlutterSecureStorage` với options:
  - Android: `encryptedSharedPreferences: true`
  - iOS: `KeychainAccessibility.first_unlock_this_device`
- [ ] **1.2.2** `saveVaultCredentials(...)` — pin_hash, recovery_salt, wrapped_vdk
- [ ] **1.2.3** `getRecoverySalt()`, `getWrappedVdk()`, `isVaultInitialized()`
- [ ] **1.2.4** `clearAll()` — reset vault (dev / xóa toàn bộ data)

**Acceptance:**

- [ ] Đọc/ghi trên thiết bị thật Android + iOS
- [ ] Uninstall app → mất hết credentials

**Ghi chú bổ sung:**

```
```

---

### 1.3 PBKDF2 & Key Hierarchy

**Services:** `Pbkdf2Service`, `KeyHierarchy`

```dart
// RecoveryKey — portable, từ PIN (dùng cho cloud + unwrap VDK)
Uint8List deriveRecoveryKey(String pin, Uint8List recoverySalt);

// VaultDataKey — random, mã hóa local data
Uint8List generateVaultDataKey();

// Wrap / unwrap VDK bằng RecoveryKey
Uint8List wrapVaultDataKey(Uint8List vdk, Uint8List recoveryKey);
Uint8List unwrapVaultDataKey(Uint8List wrapped, Uint8List recoveryKey);

// Verify PIN (hash riêng, tránh dùng RecoveryKey làm verifier)
bool verifyPin(String pin, String storedHash, Uint8List recoverySalt);
```

**Tasks:**

- [ ] **1.3.1** PBKDF2-HMAC-SHA256, 100_000 iterations, output 32 bytes
- [ ] **1.3.2** `recovery_salt` random 16 bytes — lưu local + sẽ copy vào cloud manifest
- [ ] **1.3.3** `VaultDataKey` random 32 bytes — **không** derive từ PIN
- [ ] **1.3.4** `wrapVaultDataKey` / `unwrapVaultDataKey` — AES-256-GCM
- [ ] **1.3.5** Unit test: setup → wrap → unwrap → cùng VDK; PIN sai → unwrap fail

**Ghi chú bổ sung:**

```
```

---

### 1.3b Biometric Key Service

**Service:** `BiometricKeyService` — package `local_auth` + platform secure storage

| Method | Hành vi |
|--------|---------|
| `isAvailable()` | Device có Face ID / fingerprint không |
| `wrapVaultDataKeyWithBiometric(vdk)` | Lưu VDK vào Keystore/Keychain, yêu cầu biometric để đọc |
| `unwrapVaultDataKeyWithBiometric()` | Prompt sinh trắc học → trả VDK |
| `deleteBiometricWrap()` | Khi user tắt biometric hoặc đổi PIN |

**Platform notes:**

- **Android:** `flutter_secure_storage` + `AndroidOptions.biometric*` hoặc `local_auth` + EncryptedSharedPreferences với `setUserAuthenticationRequired`
- **iOS:** Keychain item `kSecAttrAccessControl` = `biometryCurrentSet` — invalidate khi đổi Face ID

**Tasks:**

- [ ] **1.3b.1** Implement `BiometricKeyService`
- [ ] **1.3b.2** Sau setup PIN thành công → prompt bật biometric → wrap VDK
- [ ] **1.3b.3** Unlock: thử biometric trước → fallback PIN
- [ ] **1.3b.4** Đổi Face ID hệ thống → invalidate wrap → yêu cầu PIN 1 lần → re-wrap

**Acceptance:**

- [ ] Biometric unlock không cần nhập PIN
- [ ] Gỡ app → mất biometric wrap (expected)
- [ ] Simulator: fallback PIN vẫn OK

**Ghi chú bổ sung:**

```
```

---

### 1.4 Key Session Manager

**Service:** `KeySessionManager` (singleton)

| Method | Hành vi |
|--------|---------|
| `setupVault(pin, {enableBiometric})` | Tạo RecoveryKey, VDK, wrap, mở Isar |
| `unlockWithPin(pin)` | RecoveryKey → unwrap VDK → mở Isar |
| `unlockWithBiometric()` | Biometric → unwrap VDK → mở Isar |
| `lock()` | Đóng Isar, zeroize `_vaultDataKey` trong RAM |
| `vaultDataKey` | Getter — throw nếu locked |
| `recoveryKey` | Getter — chỉ có sau unlock PIN (dùng export backup) |
| `getRecoveryExportPayload()` | Zip stub cho phase 3 cloud upload |

**Tasks:**

- [ ] **1.4.1** Lifecycle observer + auto-lock timer
- [ ] **1.4.2** `AuthState`: `setupRequired` \| `locked` \| `unlocked`
- [ ] **1.4.3** Không persist `VaultDataKey` / `RecoveryKey` plaintext ra disk
- [ ] **1.4.4** `RecoveryExportService` — build `backup.enc` bytes (test local, phase 3 upload cloud)

**Acceptance:**

- [ ] Sau `lock()`, gọi `sessionKey` throw exception
- [ ] Background app > timeout → auto lock

**Ghi chú bổ sung:**

```
```

---

### 1.5 Isar Database

**Collections:**

```dart
@collection
class DocumentEntity {
  Id id = Isar.autoIncrement;
  late String uuid;           // UUID v4 string
  late String title;
  @Enumerated(EnumType.name)
  late DocumentType type;     // cccd | drivingLicense | passport | other
  late DateTime createdAt;
  late DateTime updatedAt;
  String? encryptedFilePath;  // relative path trong app documents
  String? encryptedThumbPath;
  String? metadataJson;       // OCR fields, custom tags — optional
}

@collection
class AppSettingsEntity {
  Id id = 1;                  // singleton
  int autoLockSeconds = 60;
  bool biometricEnabled = false;
  DateTime? lastBackupAt;
}
```

**Tasks:**

- [ ] **1.5.1** Tạo `lib/data/local/schemas/` + chạy `build_runner`
- [ ] **1.5.2** `IsarService.open(Uint8List vaultDataKey)` — encryptionKey = VDK
- [ ] **1.5.3** `DocumentDao`: CRUD + watch stream cho vault list
- [ ] **1.5.4** Index: `uuid` unique, `type`, `createdAt`

**Acceptance:**

- [ ] Mở Isar với key A, lock, mở lại với key B (sai PIN) → fail / empty
- [ ] File `.isar` trên disk không đọc được bằng tool thường khi chưa có key

**Ghi chú bổ sung:**

```
```

---

## Tuần 2 — File Encryption & Auth UI

### 2.1 AES File Encryption

**Service:** `FileEncryptionService`

**Format file `.enc` (đề xuất):**

```
[4 bytes magic "SFV1"][12 bytes IV][16 bytes GCM tag][ciphertext...]
```

**Tasks:**

- [ ] **2.1.1** `encryptBytes(plain, vaultDataKey)` — dùng **VaultDataKey**, không RecoveryKey
- [ ] **2.1.2** `decryptBytes(Uint8List encrypted, Uint8List key)` → `Uint8List`
- [ ] **2.1.3** `saveEncryptedFile(bytes, String relativePath)` → full path
- [ ] **2.1.4** `readEncryptedFile(String path)` → bytes
- [ ] **2.1.5** Thư mục: `{appDocuments}/vault/files/`, `{appDocuments}/vault/thumbs/`
- [ ] **2.1.6** Unit test round-trip + tampered file throws

**Ghi chú bổ sung:**

```
```

---

### 2.2 Document Repository

**Interface:** `domain/repositories/document_repository.dart`

```dart
Future<DocumentEntity> create({required String title, required DocumentType type, required Uint8List fileBytes});
Future<void> updateTitle(String uuid, String title);
Future<void> delete(String uuid);  // xóa metadata + file .enc
Future<List<DocumentEntity>> getAll();
Stream<List<DocumentEntity>> watchAll();
Future<Uint8List> decryptFile(String uuid);  // cần unlocked
```

**Tasks:**

- [ ] **2.2.1** `DocumentRepositoryImpl` orchestrate DAO + FileEncryption
- [ ] **2.2.2** Tạo thumbnail JPEG nhỏ (max 200px) khi save — package `image` (có thể defer sang phase 2)
- [ ] **2.2.3** Đăng ký repository trong GetIt

**Ghi chú bổ sung:**

```
```

---

### 2.3 Auth UI (functional, chưa polish)

**Màn hình:**

| Route | Widget | Mô tả |
|-------|--------|-------|
| `/setup-pin` | `SetupPinScreen` | PIN 2 lần + gợi ý bật sinh trắc học |
| `/unlock` | `UnlockPinScreen` | Nút Face ID trước, fallback nhập PIN |
| `/vault` | `VaultPlaceholderScreen` | List document + thêm file test |

**Cubit:**

- [ ] **2.3.1** `AuthCubit` — `setupVault`, `unlockWithBiometric`, `unlockWithPin`, `lock`
- [ ] **2.3.2** `PinInputWidget` + `BiometricUnlockButton`
- [ ] **2.3.3** Navigate: chưa init → setup; locked → unlock; unlocked → vault
- [ ] **2.3.4** Dev menu: "Export backup test" → lưu file `.enc` local (verify decrypt bằng PIN)

**Acceptance:**

- [ ] Flow: setup → biometric unlock → vault → kill app → biometric unlock lại
- [ ] Tắt biometric → unlock bằng PIN
- [ ] Export backup → xóa app data → import backup + PIN → vault restored (test local, cloud phase 3)

**Ghi chú bổ sung:**

```
```

---

### 2.4 Đổi PIN

**Tasks:**

- [ ] **2.4.1** Verify PIN cũ → derive `oldRecoveryKey` → unwrap VDK
- [ ] **2.4.2** PIN mới → `newRecoveryKey` → re-wrap VDK (VDK **không đổi** → không re-encrypt files)
- [ ] **2.4.3** Re-wrap biometric với VDK hiện tại
- [ ] **2.4.4** Cập nhật `recovery_salt` optional (giữ salt cũ đơn giản hơn) — ghi chú quyết định

> **Lợi ích kiến trúc VDK tách biệt:** Đổi PIN chỉ re-wrap, không quét lại toàn bộ file `.enc`.

```
Quyết định đổi PIN (điền):
- [ ] Giữ recovery_salt cũ, chỉ đổi PIN → RecoveryKey mới
- [ ] Đổi cả recovery_salt (bảo mật hơn, phải backup lại cloud)
```

---

## Testing checklist Phase 1

| Test | File | Pass |
|------|------|------|
| RecoveryKey derive deterministic | `test/core/crypto/pbkdf2_service_test.dart` | [ ] |
| VDK wrap/unwrap round-trip | `test/core/crypto/key_hierarchy_test.dart` | [ ] |
| AES file round-trip | `test/core/crypto/aes_service_test.dart` | [ ] |
| Wrong PIN unwrap fail | `test/core/security/key_session_manager_test.dart` | [ ] |
| Backup export → import PIN | `test/core/security/recovery_export_test.dart` | [ ] |
| Document CRUD mock | `test/data/document_repository_test.dart` | [ ] |

---

## Packages Phase 1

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
  uuid: ^4.5.1
  go_router: ^14.8.1
  local_auth: ^2.3.0
  archive: ^4.0.4          # backup zip (recovery export)

dev_dependencies:
  isar_generator: ^3.1.0
  build_runner: ^2.4.15
  mocktail: ^1.0.4
```

---

## Rủi ro Phase 1

| Rủi ro | Mức | Mitigation |
|--------|-----|------------|
| Quên PIN = mất cloud backup | Cao | Cảnh báo setup; recovery phrase (D7) |
| User nghĩ biometric = khóa cloud | Trung bình | Onboarding giải thích rõ 3 lớp khóa |
| Đổi Face ID → mất biometric wrap | Thấp | Fallback PIN + re-wrap |
| Isar encryption key rotation | Thấp | VDK cố định, đổi PIN chỉ re-wrap |
| Simulator không test biometric | Thấp | Test PIN path + device thật |

---

## Sign-off Phase 1

- [ ] Review kỹ thuật crypto
- [ ] Test manual trên Android
- [ ] Test manual trên iOS
- [ ] Cập nhật trạng thái trong [safe-folio-roadmap.md](./safe-folio-roadmap.md)
- [ ] Chuyển **Phase** trong [AGENTS.md](../AGENTS.md) → Phase 2

**Ngày hoàn thành dự kiến:** _______________

**Ghi chú tổng phase:**

```
```
