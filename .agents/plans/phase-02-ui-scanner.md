# Phase 2 — UI/UX & Bộ Quét Tài liệu

| | |
|---|---|
| **Thời gian** | Tuần 3–4 |
| **Trạng thái** | `chưa bắt đầu` |
| **Phụ thuộc** | Phase 1 hoàn thành (vault CRUD, unlock, file encrypt) |
| **Chặn phase tiếp** | Phase 3 cần document flow ổn định để backup |

---

## Mục tiêu

Giao diện vault cao cấp (dark + glassmorphism), quét giấy tờ native-quality, onboarding, xem chi tiết document.

## Deliverable cuối phase

- [ ] Vault home đẹp, card theo loại giấy tờ
- [ ] Quét CCCD/bằng lái trên Android (ML Kit) + iOS (VisionKit)
- [ ] Xem chi tiết ảnh/PDF đã giải mã
- [ ] Onboarding 3 slide

---

## Quyết định cần chốt

| # | Câu hỏi | Đề xuất | Quyết định của bạn |
|---|---------|---------|-------------------|
| D1 | Accent color | Emerald `#10B981` | |
| D2 | Font | Inter (Google Fonts) | |
| D3 | iOS scanner plugin | Spike 2 plugin, chọn 1 | |
| D4 | Hỗ trợ PDF phase 2? | Có — import từ file picker | |
| D5 | Grid layout | 2 cột phone, 3 cột tablet | |
| D6 | Tên hiển thị app | Safe Folio | |

---

## Tuần 3 — Design System & Vault UI

### 3.1 Theme & Design Tokens

**File:**

```
lib/ui/theme/
├── app_colors.dart
├── app_typography.dart
├── app_theme.dart
├── app_spacing.dart
└── glass_decoration.dart
```

**Palette đề xuất:**

| Token | Light | Dark (default) |
|-------|-------|----------------|
| `background` | — | `#0D0D12` |
| `surface` | — | `#16161F` |
| `surfaceGlass` | — | `rgba(255,255,255,0.06)` |
| `accent` | — | `#10B981` |
| `accentGold` | — | `#D4AF37` |
| `textPrimary` | — | `#F5F5F7` |
| `textSecondary` | — | `#8E8E93` |
| `danger` | — | `#FF453A` |

**Tasks:**

- [ ] **3.1.1** `ThemeData` dark only (phase 2)
- [ ] **3.1.2** `GlassCard` widget — `BackdropFilter(blur: 12)`, border `1px white 10%`
- [ ] **3.1.3** `SafeFolioScaffold` — gradient background subtle
- [ ] **3.1.4** Icon set: shield, scan, cloud-off, lock

**Ghi chú thiết kế (Figma / reference):**

```
Link Figma / screenshot tham khảo:
```

---

### 3.2 Document Card Components

**Widgets:**

| Widget | Mô tả |
|--------|-------|
| `CccdCard` | Tỉ lệ 1.586:1, chip icon, tên blur, số CCCD mask `***` |
| `DrivingLicenseCard` | Landscape mini, icon xe |
| `GenericDocumentCard` | Folder + title + date |
| `DocumentCardFactory` | Switch theo `DocumentType` |

**Tasks:**

- [ ] **3.2.1** Thiết kế card với glassmorphism + shadow nhẹ
- [ ] **3.2.2** Thumbnail decrypt on-demand, `MemoryImage` cache trong Cubit (clear on lock)
- [ ] **3.2.3** Long press → context menu: đổi tên, xóa
- [ ] **3.2.4** Hero animation `uuid` tag vault → detail

**Acceptance:**

- [ ] Lock app → thumbnail cache cleared
- [ ] 20+ cards scroll mượt 60fps

**Ghi chú bổ sung:**

```
```

---

### 3.3 Vault Home Screen

**Route:** `/vault` → `VaultHomeScreen`

**Layout:**

```
┌─────────────────────────────┐
│  Safe Folio          [⚙️]   │
│  🔒 Vault của bạn           │
├─────────────────────────────┤
│  ┌──────┐  ┌──────┐         │
│  │ CCCD │  │ GPLX │         │
│  └──────┘  └──────┘         │
│  ┌──────┐  ┌──────┐         │
│  │ ...  │  │  +   │         │
│  └──────┘  └──────┘         │
├─────────────────────────────┤
│         [ 📷 Quét ]         │  ← FAB extended
└─────────────────────────────┘
```

**Cubit:** `VaultCubit` — `watchAll()`, `deleteDocument()`, `lockVault()`

**Tasks:**

- [ ] **3.3.1** Replace placeholder vault từ phase 1
- [ ] **3.3.2** Empty state illustration + CTA "Quét giấy tờ đầu tiên"
- [ ] **3.3.3** Pull-to-refresh (re-fetch stream)
- [ ] **3.3.4** Search/filter theo tên (optional)

**Ghi chú bổ sung:**

```
```

---

### 3.4 Onboarding

**Route:** `/onboarding` — chỉ hiện lần đầu (`shared_preferences` flag)

| Slide | Nội dung | Illustration |
|-------|----------|--------------|
| 1 | Dữ liệu mã hóa trên máy bạn | Shield + lock |
| 2 | Quét giấy tờ trong vài giây | Camera + card |
| 3 | Sao lưu cloud ẩn (sắp có) | Cloud + eye-off |

**Tasks:**

- [ ] **3.4.1** `OnboardingScreen` — PageView + dots
- [ ] **3.4.2** Nút Skip / Tiếp tục / Bắt đầu
- [ ] **3.4.3** Sau onboarding → setup PIN (nếu chưa) hoặc unlock

**Ghi chú copy tiếng Việt:**

```
Slide 1:
Slide 2:
Slide 3:
```

---

## Tuần 4 — Scanner & Document Detail

### 4.1 Scanner Abstraction

**Interface:** `lib/features/scan/domain/document_scanner_service.dart`

```dart
abstract class DocumentScannerService {
  Future<ScanResult?> scan();  // null = user cancel
}

class ScanResult {
  final Uint8List imageBytes;
  final List<Uint8List>? multiPage;  // optional
}
```

**Implementations:**

- [ ] **4.1.1** `MlKitDocumentScanner` — Android
- [ ] **4.1.2** `VisionKitDocumentScanner` — iOS (plugin TBD)
- [ ] **4.1.3** `FakeDocumentScanner` — cho widget test / emulator
- [ ] **4.1.4** Register trong GetIt theo `Platform.isAndroid/isIOS`

**Spike iOS plugin (điền kết quả):**

| Plugin | Hoạt động | Ghi chú |
|--------|-----------|---------|
| `cunning_document_scanner` | | |
| `flutter_doc_scanner` | | |
| Custom platform channel | | |

**Ghi chú bổ sung:**

```
```

---

### 4.2 Scan Flow UI

**Flow:**

```
VaultHome → [Quét] → Scanner native UI → Preview → Nhập tên + chọn loại → Lưu
```

**Screens:**

- [ ] **4.2.1** `ScanPreviewScreen` — crop preview, rotate, retake
- [ ] **4.2.2** `SaveDocumentScreen` — title TextField, type chips (CCCD/GPLX/Khác)
- [ ] **4.2.3** `ScanCubit` — orchestrate scan → encrypt → repository.create
- [ ] **4.2.4** Loading overlay "Đang mã hóa..."
- [ ] **4.2.5** Haptic feedback on success

**Acceptance:**

- [ ] Quét CCCD thật → ảnh phẳng, góc thẳng (ML Kit)
- [ ] Cancel scan → quay vault, không tạo record

**Ghi chú bổ sung:**

```
```

---

### 4.3 Document Detail Screen

**Route:** `/vault/:uuid`

**Features:**

- [ ] **4.3.1** Fullscreen image viewer — pinch zoom (`photo_view` package)
- [ ] **4.3.2** Disable screenshot (optional): `FLAG_SECURE` Android / iOS blur on background
- [ ] **4.3.3** Không có nút Share mặc định (bảo mật)
- [ ] **4.3.4** Edit title inline
- [ ] **4.3.5** Delete với confirm dialog
- [ ] **4.3.6** Metadata section (ngày tạo, loại, kích thước file)

**Ghi chú bổ sung:**

```
```

---

### 4.4 PDF Import (optional)

**Tasks:**

- [ ] **4.4.1** `file_picker` — filter `FileType.custom, allowedExtensions: ['pdf']`
- [ ] **4.4.2** Encrypt PDF bytes như ảnh
- [ ] **4.4.3** Preview: `pdfx` package
- [ ] **4.4.4** Icon card khác cho type `pdf`

**Ghi chú bổ sung:**

```
```

---

### 4.5 Settings Screen (cơ bản)

**Route:** `/settings`

| Mục | Phase 2 | Ghi chú |
|-----|---------|---------|
| Đổi PIN | ✅ | Từ phase 1 |
| Auto-lock timeout | ✅ | Slider 30s–5min |
| Sinh trắc học | Placeholder | Phase 4 |
| Sao lưu | Placeholder "Sắp có" | Phase 3 |
| Phiên bản app | ✅ | |
| Xóa toàn bộ dữ liệu | ✅ | Confirm 2 bước |

**Ghi chú bổ sung:**

```
```

---

## Testing checklist Phase 2

| Test | Pass |
|------|------|
| Widget: `CccdCard` renders | [ ] |
| Widget: empty vault state | [ ] |
| Widget: `PinInputWidget` 6 digits | [ ] |
| Manual: scan CCCD Android device | [ ] |
| Manual: scan iOS device | [ ] |
| Manual: lock clears image cache | [ ] |

---

## Packages Phase 2

```yaml
dependencies:
  google_mlkit_document_scanner: ^0.2.0
  image: ^4.5.4
  file_picker: ^8.1.7
  photo_view: ^0.15.0
  google_fonts: ^6.2.1
  shared_preferences: ^2.3.5
  # pdfx: ^2.8.0  # nếu bật PDF
  # ios scanner — điền sau spike
```

---

## Rủi ro Phase 2

| Rủi ro | Mitigation |
|--------|------------|
| ML Kit không có trên emulator | Test device + fake scanner |
| iOS plugin không ổn định | Fallback camera + manual crop |
| Thumbnail decrypt chậm | Resize thumb riêng 200px khi save |
| FLAG_SECURE ảnh hưởng UX | Làm optional trong settings |

---

## Sign-off Phase 2

- [ ] UI review / screenshot so sánh mockup
- [ ] Scan test 2 nền tảng
- [ ] Cập nhật roadmap + AGENTS.md → Phase 3

**Ngày hoàn thành dự kiến:** _______________

**Ghi chú tổng phase:**

```
```
