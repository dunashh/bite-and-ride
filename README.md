# Bite & Ride 🚚

**A food truck marketplace app for Riyadh, built with Flutter and Firebase.**

Food trucks in Saudi Arabia rely on scattered social media accounts, so customers struggle to find them and owners struggle to manage their business. Bite & Ride brings customers, food truck owners and admins together on one platform, with a live map and AI-powered features.

Graduation project, B.Sc. Computer Information Systems, Princess Nourah bint Abdulrahman University (2025–2026).

---

## Features

### Customers
- **Live food truck map**: find nearby trucks in real time (Google Maps)
- **AI recommendations**: a personalised "For You" feed based on order history and preferences (Gemini)
- **AI menu assistant**: ask questions and get meal suggestions
- **Event booking**: book a food truck for private events, with a price estimate
- **Reviews and star ratings**, plus review reminders

### Food truck owners
- Menu and live location management
- Booking requests and responses
- Announcements and event ads
- Tiered subscription plans: **Basic, Pro, Elite**

### Admins
- Platform statistics dashboard (bookings, reviews, violations)
- User account management
- Violations and suspension system
- Subscription plan control
- Support centre with live chat between admins and users
- Advertisement broadcasts

---

## Results

| Metric | Result |
|---|---|
| System Usability Scale (SUS) | **89.5**, rated "Excellent" (industry benchmark: 68) |
| Menu loading time | 289 ms on average |
| Search response time | 1.2 s on average |

Testing covered functional, integration, non-functional and user acceptance testing across all three user roles. All participants completed every task assigned to their role.

---

## Tech stack

- **Flutter & Dart**: one codebase for Android and iOS
- **Firebase**: Firestore real-time database, authentication and notifications
- **Firebase AI (Gemini)**: recommendations and the menu assistant
- **Google Maps Flutter**: live truck tracking
- **Figma**: UI design and prototyping
- **UML**: use case and sequence diagrams

Architecture: three layers (presentation, application, database), developed with an Agile methodology.

---

## Screenshots

| Home | Live map | Truck menu | AI assistant | Admin dashboard |
|---|---|---|---|---|
| <img src="screenshots/home.png" width="160"> | <img src="screenshots/map.png" width="160"> | <img src="screenshots/menu.png" width="160"> | <img src="screenshots/ai-assistant.png" width="160"> | <img src="screenshots/admin-dashboard.png" width="160"> |

---

## Getting started

```bash
git clone https://github.com/dunashh/bite-and-ride.git
cd bite-and-ride
flutter pub get
flutter run
```

You need your own Firebase project and Google Maps API key to run the app.

---

## Team

- Noura Alomair
- Duna Alsharif
- Shuruq Almutairi
- Sarah Alqahtani
- Shaden Wathlan

