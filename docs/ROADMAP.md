# Hardening Roadmap

## Phase 1: Security Hardening ✅ COMPLETE

### Implemented
- [x] `SecureLocalStorage` - Encrypted token storage
- [x] PKCE Auth Flow - Proof Key for Code Exchange
- [x] `IdempotencyHelper` - Prevent duplicate orders
- [x] `CheckoutResult` - State machine for checkout

### Files Created
- `lib/core/utils/secure_storage.dart`
- `lib/core/utils/checkout_utils.dart`

## Phase 2: Premium UI (IN PROGRESS)

### Tasks
- [ ] Fix Footer navigation consistency
- [ ] Add Splash animation
- [ ] Improve product cards
- [ ] Add Wishlist feature

## Phase 3: Scaling Preparation

### Tasks
- [ ] Create server-side aggregation RPC
- [ ] Add pg_trgm search indexing
- [ ] Enable connection pooling

## Phase 4: Observability

### Tasks
- [ ] Add Sentry/Crashlytics
- [ ] Add basic metrics

## Phase 5: Cost Control

### Tasks
- [ ] Move images to Cloudinary
- [ ] Add rate limiting

## Phase 6: Code Health

### Tasks
- [ ] Split AppState into AuthState, CartState
- [ ] Add critical tests

---

## Progress Tracking

| Phase | Status | Completion |
|-------|--------|------------|
| Security | ✅ Complete | 100% |
| Premium UI | 🔄 In Progress | 30% |
| Scaling | ⏳ Pending | 0% |
| Observability | ⏳ Pending | 0% |
| Cost Control | ⏳ Pending | 0% |
| Code Health | ⏳ Pending | 0% |
