# IronMarket for iOS

Native iOS marketplace for **Vehicles**, **Machinery**, **Heavy Equipment**, and **Power Sports**. This slice covers browsing, listing detail, category filters, location/distance search, user accounts, persistent saved listings, buyer–seller messaging, creating listings with photo uploads, and seller listing management.

IronMarket has no social features: no feeds, follows, likes, stories, comments, or public activity streams.

## Requirements

- Xcode 16 or later
- iOS 17+ Simulator or device
- Optional: [XcodeGen](https://github.com/yonaskolb/XcodeGen) if you want to regenerate `IronMarket.xcodeproj`

The generated Xcode project is committed, so you can open `IronMarket.xcodeproj` directly.

## Open and run

1. Open `IronMarket.xcodeproj` in Xcode.
2. Select the **IronMarket** scheme and an iOS Simulator.
3. Run.

`Config.xcconfig` ships the live Supabase project URL and publishable client key, so a fresh launch loads the catalog from Supabase. `MockListingRepository` remains available for unit tests and as a fallback when the URL or key is blank.

Preset cities in the location sheet (Charlotte, Atlanta, Nashville, Dallas, Denver) make distance search easy without Simulator location spoofing.

## Wire Supabase

The app reads credentials from build settings and exposes them through `Info.plist`.

Default live values in `Config.xcconfig`:

```
SUPABASE_URL = https://ipowhzwiagcydskvjxko.supabase.co
SUPABASE_PUBLISHABLE_KEY = sb_publishable_…
```

Use the **publishable** key (`sb_publishable_...`) or the legacy anon key. Do not put a secret or `service_role` key in the app.

To point at another project, copy the example file and override the values:

```bash
cp Config.local.xcconfig.example Config.local.xcconfig
```

`Config.xcconfig` includes `Config.local.xcconfig` when that file exists. `Info.plist` exposes `SUPABASE_URL` and `SUPABASE_PUBLISHABLE_KEY` to `SupabaseConfig`.

When both values are present, `AppContainer` uses live repositories:

- Catalog: `GET /rest/v1/categories`, `GET /rest/v1/listings`, `POST /rest/v1/rpc/listings_within_radius`, `GET /rest/v1/listing_images`
- Auth: GoTrue `/auth/v1/signup`, `/auth/v1/token?grant_type=password`, `/auth/v1/token?grant_type=refresh_token`, `/auth/v1/logout`, `/auth/v1/user`
- Profiles: `GET /rest/v1/profiles`, `PATCH /rest/v1/profiles?id=eq.<uid>`
- Favorites: `GET/POST/DELETE /rest/v1/favorites`
- Messaging: `GET/POST /rest/v1/conversations`, `GET/POST /rest/v1/messages`
- Seller listings: `POST/PATCH/DELETE /rest/v1/listings`, `POST /rest/v1/listing_images`
- Photos: `POST /storage/v1/object/listing-images/<user_id>/<listing_id>/<uuid>.jpg`

Authenticated PostgREST calls send `Authorization: Bearer <access_token>`. Session tokens are stored in the Keychain and refreshed automatically when they expire or are near expiry.

If sign-up requires email confirmation, the app shows a confirmation notice instead of treating the account as signed in.

If the URL or key is blank, the app falls back to mock data.

`Config.local.xcconfig` is gitignored.

## Location permission

`Info.plist` includes `NSLocationWhenInUseUsageDescription`. The location sheet can use the device coordinate or a preset metro, with a radius of 25, 50, 100, 250 miles, or Any.

On Simulator: **Features → Location → Custom Location**, or pick a preset city in the app.

## Tests

```bash
xcodebuild test \
  -scheme IronMarket \
  -destination 'platform=iOS Simulator,name=iPhone 18 Pro' \
  -only-testing:IronMarketTests
```

Unit tests cover Haversine distance, category filtering, radius filtering, search matching, `PriceFormatter`, live-shape Supabase JSON decoding, auth/session handling, favorites optimistic toggle and rollback, messaging repository/store logic, listing price parsing and form validation, storage object paths, create-listing publish/rollback, and My Listings status toggle plus delete.

## Project layout

```
IronMarket/
  App/                 App entry, tab root, dependency container
  Core/Models/         Category, Listing, ListingFilter, auth, profile, messaging
  Core/Services/       Location, Supabase/mock repositories, auth, favorites, messaging
  Core/Design/         Theme, price and distance formatters
  Features/Browse/     Grid, search, category chips, location sheet, favorite buttons, + Sell
  Features/ListingDetail/
  Features/Favorites/  Saved listings
  Features/Messaging/  Inbox and conversation threads
  Features/Account/    Sign in, create account, profile, post listing, my listings
  Features/CreateListing/
  Features/MyListings/
IronMarketTests/
  Fixtures/            Live-shape Supabase JSON used by decoding tests
```

## Regenerating the Xcode project

```bash
xcodegen generate
```
