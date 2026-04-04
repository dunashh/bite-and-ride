# Bite & Ride – Project Context for Claude

## What This Project Is
A Flutter food truck marketplace app for Saudi Arabia.
Three roles: Customer, Owner, Admin.
All prices in SAR. Market: Riyadh.

## Project Location
`C:/Users/Saudicycling/Desktop/tast/ride_and_bite/`
(The folder on disk is "tast" — the user sometimes calls it "test")

## Design Rules (follow always)
- Primary: Sage green `AppColors.sageDark` (#5F8F8B)
- Accent: Yellow `AppColors.buttonYellow` (#F2D96B)
- Background: `AppColors.background` (#DDE5E0)
- Cards: white, 14px radius, `BoxShadow(blurRadius:8, offset:Offset(0,2), color:black@6%)`
- Fonts: Poppins (body via GoogleFonts), Playfair Display italic (hero headers)
- Buttons: yellow gradient, 30px radius — OR black for Apple Pay
- All new screens must use `AppColors` — never hardcode colors except payment logos
- Always `withValues(alpha: x)` not `withOpacity(x)` (project convention)

## Architecture
- No state management library — plain StatefulWidget + setState
- Navigation: `MaterialPageRoute` (push/pop)
- No backend — all data is hardcoded/local
- Entry: `main.dart` → `WelcomeScreen`

## Role Entry Points
- Owner  → `owner_login_page.dart` → `owner_main_screen.dart` (5 tabs)
- Customer → `customer_signup_screen.dart` / `customer_login_screen.dart` → `customer_home_screen.dart`
- Admin  → `admin_login_screen.dart` → `admin_main_screen.dart` (5 tabs)

## Owner Section – Current State
- Dashboard (`owner_dashboard_screen.dart`): requests location permission on load, Subscription card taps → OwnerSubscriptionScreen
- Subscription (`owner_subscription_screen.dart`): 3 plans (Basic SAR 89/3mo, Pro SAR 139/6mo, Elite SAR 239/yr), payment bottom sheet (Apple Pay, Visa, Mastercard)
- 5 tabs: Home, Menu, Bookings, Account, Reviews

## Recently Completed Work
1. Added location permission request (permission_handler) to Owner Dashboard
2. Created Subscription Plan screen with 3 packages
3. Created Payment bottom sheet (Apple Pay + Visa + Mastercard)

## Key Dependencies
```yaml
google_fonts: ^6.1.0
google_maps_flutter: ^2.10.0
flutter_polyline_points: ^2.1.0
url_launcher: ^6.3.1
permission_handler: ^11.3.0
```

## Conventions
- Private helper classes use underscore prefix: `_PlanCard`, `_StatusCard`
- Keep all logic inside the screen file unless it's truly reusable
- SAR currency, Arabic/English bilingual context expected
