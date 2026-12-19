# IronMarket for iOS

Native iOS marketplace for **Vehicles**, **Machinery**, **Heavy Equipment**, and **Power Sports**. This first slice covers browsing, listing detail, category filters, and location/distance search.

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

When both values are present, `AppContainer` uses `SupabaseListingRepository`, which calls:

- `GET /rest/v1/categories?select=*&order=sort_order.asc`
- `POST /rest/v1/rpc/listings_within_radius` with `p_lat`, `p_lng`, `p_radius_miles`, `p_category_slug`, and `p_search`
- `GET /rest/v1/listings` when no location is selected
- `GET /rest/v1/listing_images?select=*&order=sort_order.asc` for gallery photos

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

Unit tests cover Haversine distance, category filtering, radius filtering, search matching, `PriceFormatter`, and decoding of live-shape Supabase JSON for categories, listings, listing images, and `listings_within_radius`.

## Project layout

```
IronMarket/
  App/                 App entry, tab root, dependency container
  Core/Models/         Category, Listing, ListingFilter
  Core/Services/       Location, distance, Supabase/mock repositories
  Core/Design/         Theme, price and distance formatters
  Features/Browse/     Grid, search, category chips, location sheet
  Features/ListingDetail/
  Features/Favorites/  Placeholder for phase 2
  Features/Messaging/  Placeholder for phase 2
  Features/Account/    Placeholder for phase 2
IronMarketTests/
  Fixtures/            Live-shape Supabase JSON used by decoding tests
```

## Regenerating the Xcode project

```bash
xcodegen generate
```
