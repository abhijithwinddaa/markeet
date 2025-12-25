# Markeet Architecture Overview

## High-Level Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                     FLUTTER APP                              │
├─────────────────────────────────────────────────────────────┤
│  Presentation Layer                                          │
│  └── screens/ (UI widgets)                                  │
│                                                              │
│  Business Logic Layer                                        │
│  └── providers/app_state.dart (Global state)                │
│                                                              │
│  Data Layer                                                  │
│  └── core/utils/ (API helpers, secure storage)              │
└─────────────────────────────────────────────────────────────┘
                           │ HTTPS
                           ▼
┌─────────────────────────────────────────────────────────────┐
│                     SUPABASE                                 │
├─────────────────────────────────────────────────────────────┤
│  PostgREST API (Auto-generated REST endpoints)              │
│  Row Level Security (RLS) for authorization                 │
│  GoTrue (Authentication)                                    │
│  Realtime (WebSocket subscriptions)                         │
│  Storage (Product images)                                   │
└─────────────────────────────────────────────────────────────┘
```

## Database Schema

### Core Tables
- `profiles` - User info + is_seller flag
- `sellers` - Store details, location
- `products` - Product catalog
- `product_variants` - Size/color variants
- `categories` - Product categories
- `cart` - User cart items
- `orders` - Completed orders
- `order_items` - Order line items
- `emi_applications` - EMI financing

## Authentication Flow

1. User opens app → Check Supabase session
2. If no session → Redirect to /auth
3. Login → Supabase GoTrue → JWT token
4. Token stored in secure storage (encrypted)
5. Session refresh handled automatically

## Security Features

1. **Encrypted Token Storage** - FlutterSecureStorage
2. **PKCE Auth Flow** - Proof Key for Code Exchange
3. **Row Level Security** - Database-level authorization
4. **Retry with Backoff** - Network resilience

## API Request Pattern

```dart
// All API calls use retry mechanism
final data = await retry(() => 
  supabase.from('products').select()
);

// Retry: 3 attempts with exponential backoff
// 800ms → 1600ms → 2400ms
```
