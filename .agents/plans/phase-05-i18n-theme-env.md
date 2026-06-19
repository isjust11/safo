# Phase 5 — Ngôn ngữ, Theme & Cấu hình môi trường

| | |
|---|---|
| **Thời gian** | Tuần 9–10 |
| **Trạng thái** | `đang triển khai` |
| **Phụ thuộc** | Phase 1–4 |
| **Mục tiêu** | App đa ngôn ngữ (vi/en), theme light/dark/system, env config tập trung |

---

## Mục tiêu

- Quản lý ngôn ngữ (vi / en / theo hệ thống)
- Quản lý theme (sáng / tối / theo hệ thống)
- `AppEnv` — một nơi đọc `--dart-define` và hiển thị trạng thái (debug)

## Deliverable cuối phase

- [ ] Chuyển ngôn ngữ trong Settings → UI cập nhật ngay
- [ ] Chuyển theme → toàn app đổi màu
- [ ] `AppEnv` gom RevenueCat + APP_ENV
- [ ] ARB vi + en cho màn hình chính (settings, auth, vault, onboarding)

---

## Quyết định

| # | Câu hỏi | Đề xuất | Quyết định |
|---|---------|---------|------------|
| D1 | Ngôn ngữ hỗ trợ | vi, en | |
| D2 | Mặc định locale | Theo hệ thống | |
| D3 | Theme mặc định | Dark (brand) | |
| D4 | APP_ENV values | dev, staging, production | |
| D5 | Lưu prefs | SharedPreferences | |

---

## Cấu trúc code

```
lib/
├── core/config/app_env.dart
├── features/preferences/
│   ├── data/user_preferences_repository.dart
│   └── cubit/app_preferences_cubit.dart
├── l10n/
│   ├── app_en.arb
│   └── app_vi.arb
└── ui/theme/app_theme.dart      # light + dark
```

---

## Tasks

### 5.1 AppEnv
- [x] `AppEnv` — APP_ENV, RevenueCat keys, dev flags
- [x] `RevenueCatConfig` delegate sang `AppEnv`
- [x] Màn hình / dialog thông tin env (debug)

### 5.2 i18n
- [x] `l10n.yaml` + `flutter gen-l10n`
- [x] `app_en.arb`, `app_vi.arb`
- [x] `MaterialApp` — locale, delegates, supportedLocales
- [x] Migrate: settings, auth, vault home, onboarding

### 5.3 Theme
- [x] `AppTheme.light()` + palette light
- [x] `ThemeMode` lưu SharedPreferences
- [x] Settings UI chọn theme

### 5.4 Preferences
- [x] `UserPreferencesRepository`
- [x] `AppPreferencesCubit` ở root app
- [x] Settings — language + theme pickers

---

## Packages Phase 5

```yaml
dependencies:
  flutter_localizations:
    sdk: flutter
  intl: any
```

---

## Sign-off Phase 5

- [ ] Đổi vi ↔ en trên device
- [ ] Light / dark / system hoạt động
- [ ] `flutter analyze` pass

**Ngày hoàn thành dự kiến:** _______________
