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

With no Supabase keys configured, the app loads 12 seeded sample listings from `MockListingRepository`. That is enough to browse, filter, and open listing detail on Simulator.

Preset cities in the location sheet (Charlotte, Atlanta, Nashville, Dallas, Denver) make distance search easy without Simulator location spoofing.

## Wire Supabase

The app reads credentials from build settings. It never hardcodes secrets.

1. Copy the example file:

   ```bash
   cp Config.local.xcconfig.example Config.local.xcconfig
   ```

2. Set your project values in `Config.local.xcconfig`:

   ```
   SUPABASE_URL = https://YOUR_PROJECT_REF.supabase.co
   SUPABASE_PUBLISHABLE_KEY = YOUR_SUPABASE_PUBLISHABLE_KEY
   ```

   Use the **publishable** key (`sb_publishable_...`) or the legacy anon key. Do not put a secret or `service_role` key in the app.

3. Rebuild. `Config.xcconfig` includes `Config.local.xcconfig` when that file exists, and `Info.plist` exposes `SUPABASE_URL` and `SUPABASE_PUBLISHABLE_KEY` to `SupabaseConfig`.

When both values are present, `AppContainer` uses `SupabaseListingRepository`, which calls:

- `GET /rest/v1/categories`
- `POST /rest/v1/rpc/listings_within_radius` with `p_lat`, `p_lng`, `p_radius_miles`, `p_category_slug`, and `p_search`
- `GET /rest/v1/listings` when no location is selected
- `GET /rest/v1/listing_images` for gallery photos

If the URL or key is blank, the app falls back to mock data.

`Config.local.xcconfig` is gitignored. Do not commit live keys.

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

Unit tests cover Haversine distance, category filtering, radius filtering, search matching, and `PriceFormatter`.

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
```

## Regenerating the Xcode project

```bash
xcodegen generate
```
