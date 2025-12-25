# Markeet - E-commerce Mobile Application

A premium Flutter e-commerce application with Supabase backend.

## Tech Stack

| Component | Technology |
|-----------|------------|
| Frontend | Flutter 3.38.3 |
| Backend | Supabase (PostgreSQL) |
| State Management | Provider |
| Routing | GoRouter |
| Auth | Supabase GoTrue + PKCE |

## Project Structure

```
lib/
├── main.dart               # App entry, routing
├── config/                 # Environment config
├── core/
│   ├── theme/              # App theming
│   └── utils/              # Helpers (retry, secure storage, checkout)
├── models/                 # Data classes
├── providers/              # State management (AppState)
├── screens/                # Feature-based screens
│   ├── home/               # Home, Categories
│   ├── product/            # Products, Detail, EMI
│   ├── cart/               # Cart, Checkout
│   ├── orders/             # Orders, Details
│   ├── account/            # Account page
│   ├── seller/             # Seller dashboard
│   └── auth/               # Authentication
├── services/               # API services
└── widgets/                # Shared widgets (Header, Footer)
```

## Key Features

- 🛒 Product browsing with nearby seller filtering
- 🛍️ Cart management with Supabase sync
- 📦 Order creation and tracking
- 👤 User authentication (Email, OAuth)
- 🏪 Seller dashboard for inventory management
- 💳 EMI application system

## Running the App

```bash
# Install dependencies
flutter pub get

# Run on Chrome (for testing)
flutter run -d chrome --web-port=8080

# Build for Android
flutter build apk --release
```

## Environment Variables

Create a `.env` file:
```
SUPABASE_URL=your_supabase_url
SUPABASE_ANON_KEY=your_anon_key
```
