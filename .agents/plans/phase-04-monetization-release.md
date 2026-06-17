# Phase 4 — Gói trả phí & Phát hành

| | |
|---|---|
| **Thời gian** | Tuần 7–8 |
| **Trạng thái** | `chưa bắt đầu` |
| **Phụ thuộc** | Phase 1–3 hoàn thành |
| **Mục tiêu cuối** | App trên Store, monetization hoạt động |

---

## Mục tiêu

Tích hợp RevenueCat, giới hạn free tier, biometric unlock, chuẩn bị và submit lên Google Play + App Store.

## Deliverable cuối phase

- [ ] Sandbox purchase flow OK cả 2 nền tảng
- [ ] Free: max 3 documents; Premium: unlimited + backup
- [ ] Store listing + privacy compliance
- [ ] Build release sẵn sàng submit

---

## Quyết định cần chốt

| # | Câu hỏi | Đề xuất | Quyết định của bạn |
|---|---------|---------|-------------------|
| D1 | Giá annual | 149.000₫/năm | |
| D2 | Giá lifetime | 399.000₫ | |
| D3 | Free tier limit | 3 giấy tờ | |
| D4 | Trial period | Không / 7 ngày | |
| D5 | RevenueCat entitlement ID | `premium` | |
| D6 | App name store | Safe Folio - Ví Giấy Tờ | |
| D7 | Privacy Policy URL | | |

---

## Gói sản phẩm

| Gói | Product ID (điền) | Quyền lợi |
|-----|-------------------|-----------|
| Free | — | ≤3 docs, offline, manual only |
| Annual | `safo_annual` | Unlimited docs, cloud backup, auto-backup |
| Lifetime | `safo_lifetime` | Như annual, mua 1 lần |

**Bảng so sánh Paywall:**

| Tính năng | Free | Premium |
|-----------|------|---------|
| Số giấy tờ | 3 | Không giới hạn |
| Mã hóa local | ✅ | ✅ |
| Quét tài liệu | ✅ | ✅ |
| Cloud backup | ❌ | ✅ |
| Auto-backup | ❌ | ✅ |
| Đa thiết bị restore | ❌ | ✅ |

**Ghi chú pricing / A/B test:**

```
```

---

## Tuần 7 — RevenueCat & Feature Gates

### 7.1 RevenueCat Setup

**Console setup:**

- [ ] **7.1.1** Tạo project RevenueCat
- [ ] **7.1.2** Link App Store Connect + Google Play Console
- [ ] **7.1.3** Tạo products: annual subscription + lifetime non-consumable
- [ ] **7.1.4** Entitlement `premium` gắn cả 2 products
- [ ] **7.1.5** Offering `default` với packages

**Cấu hình (điền):**

```
RevenueCat Project:
iOS API Key (public):
Android API Key (public):
App Store Product IDs:
Play Console Product IDs:
```

---

### 7.2 Subscription Service

**File:** `lib/features/subscription/`

```
├── domain/subscription_repository.dart
├── data/revenue_cat_subscription_repository.dart
├── cubit/subscription_cubit.dart
└── widgets/paywall_screen.dart
```

**Interface:**

```dart
abstract class SubscriptionRepository {
  Future<bool> isPremium();
  Stream<bool> watchPremium();
  Future<Offerings?> getOfferings();
  Future<bool> purchase(Package package);
  Future<bool> restorePurchases();
}
```

**Tasks:**

- [ ] **7.2.1** Init `Purchases.configure()` trong `main.dart` (API key theo platform)
- [ ] **7.2.2** `RevenueCatSubscriptionRepository` implementation
- [ ] **7.2.3** Cache premium status locally (encrypted prefs optional)
- [ ] **7.2.4** Handle purchase cancelled / error / pending

**Acceptance:**

- [ ] Sandbox purchase annual → `isPremium` true
- [ ] Restore purchases hoạt động sau reinstall

**Ghi chú bổ sung:**

```
```

---

### 7.3 Feature Gates

**Service:** `FeatureGateService`

| Action | Free | Premium |
|--------|------|---------|
| `canAddDocument(count)` | count < 3 | always true |
| `canUseCloudBackup()` | false | true |
| `canAutoBackup()` | false | true |

**Tasks:**

- [ ] **7.3.1** Check gate trước `DocumentRepository.create`
- [ ] **7.3.2** Check gate trước backup screen actions
- [ ] **7.3.3** Show paywall modal khi hit limit (document thứ 4)
- [ ] **7.3.4** Premium badge trong settings

**Ghi chú bổ sung:**

```
```

---

### 7.4 Paywall UI

**Screen:** `PaywallScreen`

**Layout đề xuất:**

- Header: "Mở khóa Safe Folio Premium"
- Bảng so sánh Free vs Premium
- 2 nút: Annual (highlight) + Lifetime
- Link: Khôi phục giao dịch
- Link: Điều khoản / Chính sách hoàn tiền
- Nút đóng (X)

**Tasks:**

- [ ] **7.4.1** Design theo theme dark + gold accent
- [ ] **7.4.2** Hiển thị giá localized từ RevenueCat `Package.storeProduct`
- [ ] **7.4.3** Loading state khi purchase
- [ ] **7.4.4** Success animation → dismiss paywall

**Ghi chú copy marketing:**

```
Headline:
Subheadline:
CTA Annual:
CTA Lifetime:
```

---

### 7.5 Biometric (đã thiết kế Phase 1)

Sinh trắc học đã implement ở Phase 1 — wrap `VaultDataKey` trên thiết bị. Phase 4 chỉ:

- [ ] **7.5.1** Polish UI nút Face ID trên unlock screen
- [ ] **7.5.2** Settings toggle bật/tắt biometric
- [ ] **7.5.3** Sau restore cloud trên máy mới → prompt setup biometric lại

> Không dùng biometric làm khóa cloud — xem [Phase 1 key hierarchy](./phase-01-security-database.md#kiến-trúc-khóa-phân-tầng-quan-trọng).

---

### 7.6 Auto-backup (Premium)

**Tasks:**

- [ ] **7.6.1** `workmanager` periodic task — 24h khi premium + WiFi
- [ ] **7.6.2** Settings toggle "Tự động sao lưu"
- [ ] **7.6.3** Notification khi backup fail (optional)

---

## Tuần 8 — Store Release

### 8.1 Branding & Assets

| Asset | Kích thước | Trạng thái |
|-------|------------|------------|
| App icon 1024x1024 | iOS + Android | [ ] |
| Feature graphic | 1024x500 Play Store | [ ] |
| Screenshots phone | 6 ảnh / platform | [ ] |
| Screenshots tablet | optional | [ ] |
| Promo video | optional | [ ] |

**Nội dung screenshots đề xuất:**

1. Vault home — card giấy tờ
2. Scan flow
3. Document detail
4. Backup settings
5. Paywall
6. Security onboarding

**Ghi chú designer:**

```
```

---

### 8.2 Legal & Privacy

**Tasks:**

- [ ] **8.2.1** Privacy Policy hosted (URL: _____________)
- [ ] **8.2.2** Terms of Service (optional)
- [ ] **8.2.3** In-app links: Settings → Privacy Policy (`url_launcher`)

**Google Play — Data Safety (điền):**

| Loại dữ liệu | Thu thập? | Chia sẻ? | Mã hóa? |
|--------------|-----------|----------|---------|
| Tên, email | Không | — | — |
| Ảnh/tài liệu user | Local only | Không | Có |
| Device ID | Không / analytics TBD | | |

**App Store — Privacy Nutrition Labels:**

- [ ] Data Not Collected (hoặc chỉ Purchases qua Apple)
- [ ] Encryption: "Uses encryption" — YES

**Ghi chú legal review:**

```
```

---

### 8.3 Store Listing Copy

**Google Play (điền / chỉnh):**

```
Title (30 chars):
Short description (80 chars):
Full description:
```

**App Store (điền / chỉnh):**

```
Name (30 chars):
Subtitle (30 chars):
Keywords:
Description:
```

---

### 8.4 Build & Submit

**Android:**

- [ ] **8.4.1** `key.properties` + upload keystore (không commit)
- [ ] **8.4.2** `flutter build appbundle --release`
- [ ] **8.4.3** ProGuard rules cho Google Sign-In, ML Kit, RevenueCat
- [ ] **8.4.4** Internal testing track → closed testing
- [ ] **8.4.5** Data Safety form submit

**iOS:**

- [ ] **8.4.6** Certificates + provisioning profiles
- [ ] **8.4.7** `flutter build ipa --release`
- [ ] **8.4.8** TestFlight internal testing
- [ ] **8.4.9** App Privacy questionnaire
- [ ] **8.4.10** Export compliance (encryption — exempt standard?)

**Ghi chú build issues:**

```
```

---

### 8.5 QA Checklist Pre-launch

| # | Test case | Android | iOS |
|---|-----------|---------|-----|
| 1 | Fresh install → onboarding → setup PIN | [ ] | [ ] |
| 2 | Scan + save document | [ ] | [ ] |
| 3 | Lock + unlock PIN | [ ] | [ ] |
| 4 | Add 4th doc → paywall | [ ] | [ ] |
| 5 | Purchase sandbox annual | [ ] | [ ] |
| 6 | Backup + restore | [ ] | [ ] |
| 7 | Biometric unlock | [ ] | [ ] |
| 8 | Airplane mode — app vẫn dùng offline | [ ] | [ ] |
| 9 | Wrong PIN 5x rate limit | [ ] | [ ] |
| 10 | Delete all data | [ ] | [ ] |

---

## Packages Phase 4

```yaml
dependencies:
  purchases_flutter: ^8.6.0
  local_auth: ^2.3.0
  url_launcher: ^6.3.1
  # workmanager đã có từ phase 3
```

---

## Rủi ro Phase 4

| Rủi ro | Mitigation |
|--------|------------|
| App Store reject (encryption) | Khai báo đúng export compliance |
| RevenueCat sandbox khác production | Test production trước launch |
| Pricing VN không hợp lý | Research competitor apps |
| Review delay | Submit sớm tuần 8 |

---

## Post-launch (v1.1 backlog — ghi chú)

```
- Recovery phrase / mnemonic
- Widget quick lock
- OCR extract CCCD fields
- Export PDF encrypted share
- Android tablet layout
- Wear OS / Watch quick lock
```

---

## Sign-off Phase 4

- [ ] Sandbox purchases verified
- [ ] Store listings live / submitted
- [ ] Privacy compliance signed off
- [ ] Cập nhật AGENTS.md — **Phase: Released v1.0**

**Ngày submit store:** _______________

**Ghi chú tổng phase:**

```
```
