import Foundation

struct MockListingRepository: ListingRepository {
    var categories: [Category] = Category.seeded
    var listings: [Listing] = MockListingRepository.seededListings

    func fetchCategories() async throws -> [Category] {
        categories.sorted { $0.sortOrder < $1.sortOrder }
    }

    func fetchListings(filter: ListingFilter) async throws -> [Listing] {
        ListingQuery.apply(listings, filter: filter)
    }

    func fetchListing(id: UUID) async throws -> Listing? {
        listings.first { $0.id == id }
    }

    static let seededListings: [Listing] = [
        Listing(
            id: UUID(uuidString: "eae53ac1-728c-43ba-ab8c-dded1a9a1897")!,
            sellerId: nil,
            sellerDisplayName: "Piedmont Heavy Haul",
            categoryId: UUID(uuidString: "491eb5b0-8445-4719-879d-18bb46844a72")!,
            categorySlug: "vehicles",
            title: "2017 Freightliner Cascadia 126 Sleeper Semi Truck",
            description: "2017 Freightliner Cascadia 126 raised-roof sleeper powered by a Detroit DD15 rated at 455 hp with a DT12 automated manual transmission. 72-inch sleeper with bunk heater, APU, dual 120-gallon tanks, and air-ride suspension. Recent DPF cleaning and fresh DOT inspection. Fleet maintained with full service history.",
            priceCents: 4_650_000,
            condition: "Used - Good",
            year: 2017,
            make: "Freightliner",
            model: "Cascadia 126",
            hoursOrMiles: 512_000,
            hoursOrMilesUnit: "miles",
            city: "Greensboro",
            region: "NC",
            latitude: 36.0726,
            longitude: -79.7920,
            imageURLs: urls(
                "https://images.unsplash.com/photo-1592805144716-feeccccef5ac?w=1600&q=80&auto=format&fit=crop",
                "https://images.unsplash.com/photo-1720811559395-3ed8d1b16649?w=1600&q=80&auto=format&fit=crop"
            )
        ),
        Listing(
            id: UUID(uuidString: "ef986665-dc2d-401a-a1c6-ce56a6ff4c70")!,
            sellerId: nil,
            sellerDisplayName: "Triangle Truck & Auto",
            categoryId: UUID(uuidString: "491eb5b0-8445-4719-879d-18bb46844a72")!,
            categorySlug: "vehicles",
            title: "2020 Toyota Tacoma TRD Off-Road Double Cab",
            description: "2020 Toyota Tacoma TRD Off-Road with the 3.5L V6. Bilstein shocks, locking rear differential, Multi-Terrain Select, crawl control, and skid plates. Aftermarket wheels with all-terrain tires, bed cover, and a clean interior. No accidents, dealer maintained. Great daily driver that handles trails.",
            priceCents: 3_345_000,
            condition: "Used - Excellent",
            year: 2020,
            make: "Toyota",
            model: "Tacoma TRD Off-Road",
            hoursOrMiles: 43_800,
            hoursOrMilesUnit: "miles",
            city: "Raleigh",
            region: "NC",
            latitude: 35.7796,
            longitude: -78.6382,
            imageURLs: urls(
                "https://images.unsplash.com/photo-1559416523-140ddc3d238c?w=1600&q=80&auto=format&fit=crop"
            )
        ),
        Listing(
            id: UUID(uuidString: "73426cc4-f31f-476c-bd4b-4d0550553d0d")!,
            sellerId: nil,
            sellerDisplayName: "Carolina Fleet Sales",
            categoryId: UUID(uuidString: "491eb5b0-8445-4719-879d-18bb46844a72")!,
            categorySlug: "vehicles",
            title: "2019 Ford F-150 XLT SuperCrew 4x4",
            description: "One-owner 2019 Ford F-150 XLT SuperCrew with the 3.5L EcoBoost V6 and 10-speed automatic. 4x4, tow package with integrated trailer brake controller, backup camera, SYNC 3 with Apple CarPlay, spray-in bedliner, and running boards. Clean Carfax, service records available, new tires at 52k miles. Ready for work or weekend towing.",
            priceCents: 2_899_500,
            condition: "Used - Good",
            year: 2019,
            make: "Ford",
            model: "F-150 XLT",
            hoursOrMiles: 61_400,
            hoursOrMilesUnit: "miles",
            city: "Charlotte",
            region: "NC",
            latitude: 35.2271,
            longitude: -80.8431,
            imageURLs: urls(
                "https://images.unsplash.com/photo-1551830820-330a71b99659?w=1600&q=80&auto=format&fit=crop",
                "https://images.unsplash.com/photo-1607535882326-e3bd656233b3?w=1600&q=80&auto=format&fit=crop"
            )
        ),
        Listing(
            id: UUID(uuidString: "89c5a76d-cd09-440a-9f79-e478a77d308f")!,
            sellerId: nil,
            sellerDisplayName: "Lone Star Warehouse Supply",
            categoryId: UUID(uuidString: "815bc8e3-9187-4136-b5f5-1ade05320f41")!,
            categorySlug: "machinery",
            title: "2018 Toyota 8FGU25 5,000 lb LPG Forklift",
            description: "2018 Toyota 8FGU25 cushion-tire forklift, 5,000 lb capacity, LPG powered with a 3-stage mast and side shift. Pneumatic-style solid tires in good condition, working lights and backup alarm, and recently serviced hydraulics. Runs strong and is ready for warehouse or yard duty.",
            priceCents: 1_650_000,
            condition: "Used - Good",
            year: 2018,
            make: "Toyota",
            model: "8FGU25",
            hoursOrMiles: 4_820,
            hoursOrMilesUnit: "hours",
            city: "Dallas",
            region: "TX",
            latitude: 32.7767,
            longitude: -96.7970,
            imageURLs: urls(
                "https://images.unsplash.com/photo-1620388640785-892616248ec8?w=1600&q=80&auto=format&fit=crop",
                "https://images.unsplash.com/photo-1564182843062-67664a64c9b8?w=1600&q=80&auto=format&fit=crop"
            )
        ),
        Listing(
            id: UUID(uuidString: "39a43afb-674f-43d2-9471-54550d70d07e")!,
            sellerId: nil,
            sellerDisplayName: "Midwest Harvest Co.",
            categoryId: UUID(uuidString: "815bc8e3-9187-4136-b5f5-1ade05320f41")!,
            categorySlug: "machinery",
            title: "2015 John Deere S670 Combine with 635F Flex Header",
            description: "2015 John Deere S670 STS combine with 635F 35-ft flex header and a four-wheel-drive axle. Premium cab, AutoTrac ready, yield and moisture sensors, and chopper/spreader. Separator hours are accurate per dealer inspection. Header trailer included. Field ready for the next harvest.",
            priceCents: 18_900_000,
            condition: "Used - Good",
            year: 2015,
            make: "John Deere",
            model: "S670",
            hoursOrMiles: 2_180,
            hoursOrMilesUnit: "hours",
            city: "Columbus",
            region: "OH",
            latitude: 39.9612,
            longitude: -82.9988,
            imageURLs: urls(
                "https://images.unsplash.com/photo-1635174815612-fd9636f70146?w=1600&q=80&auto=format&fit=crop",
                "https://images.unsplash.com/photo-1785930794743-3a5a5c17a838?w=1600&q=80&auto=format&fit=crop"
            )
        ),
        Listing(
            id: UUID(uuidString: "af1961db-a4ae-4146-ad17-20c711946c4b")!,
            sellerId: nil,
            sellerDisplayName: "Blue Ridge Ag Equipment",
            categoryId: UUID(uuidString: "815bc8e3-9187-4136-b5f5-1ade05320f41")!,
            categorySlug: "machinery",
            title: "2016 John Deere 6115M Utility Tractor with Loader",
            description: "2016 John Deere 6115M 4WD utility tractor, 115 hp, PowerQuad Plus transmission. Equipped with a John Deere H340 front loader, cab with air and heat, three rear SCVs, and 540/1000 PTO. Tires at about 70%. Always shedded and serviced on schedule by the local dealer.",
            priceCents: 7_250_000,
            condition: "Used - Good",
            year: 2016,
            make: "John Deere",
            model: "6115M",
            hoursOrMiles: 3_250,
            hoursOrMilesUnit: "hours",
            city: "Knoxville",
            region: "TN",
            latitude: 35.9606,
            longitude: -83.9207,
            imageURLs: urls(
                "https://images.unsplash.com/photo-1594771804886-a933bb2d609b?w=1600&q=80&auto=format&fit=crop",
                "https://images.unsplash.com/photo-1564868480822-32f714a0e763?w=1600&q=80&auto=format&fit=crop"
            )
        ),
        Listing(
            id: UUID(uuidString: "08c4006f-dbda-4ee8-9bbf-032886f5e217")!,
            sellerId: nil,
            sellerDisplayName: "Music City Contractors Supply",
            categoryId: UUID(uuidString: "c764c8cf-acbe-4a06-9eb3-64ca4cf43537")!,
            categorySlug: "heavy-equipment",
            title: "2019 Kubota SVL75-2 Compact Track Loader",
            description: "2019 Kubota SVL75-2 compact track loader with enclosed cab, heat and A/C, two-speed travel, and high-flow auxiliary hydraulics. 74.3 hp Kubota engine, 68-inch bucket included, and rubber tracks in good shape. Excellent for grading, land clearing, and site prep.",
            priceCents: 4_890_000,
            condition: "Used - Excellent",
            year: 2019,
            make: "Kubota",
            model: "SVL75-2",
            hoursOrMiles: 1_875,
            hoursOrMilesUnit: "hours",
            city: "Nashville",
            region: "TN",
            latitude: 36.1627,
            longitude: -86.7816,
            imageURLs: urls(
                "https://images.unsplash.com/photo-1763516763181-4372f2987360?w=1600&q=80&auto=format&fit=crop",
                "https://images.unsplash.com/photo-1763515188645-a09e188ad47c?w=1600&q=80&auto=format&fit=crop"
            )
        ),
        Listing(
            id: UUID(uuidString: "19da06ed-638e-4dcc-bac6-7221fe7e2dd5")!,
            sellerId: nil,
            sellerDisplayName: "Southern Dirt Works",
            categoryId: UUID(uuidString: "c764c8cf-acbe-4a06-9eb3-64ca4cf43537")!,
            categorySlug: "heavy-equipment",
            title: "2016 Caterpillar D6T XL Crawler Dozer",
            description: "2016 Caterpillar D6T XL dozer with 6-way VPAT blade, rear ripper, and enclosed cab with A/C. Cat C9.3 engine, differential steering, and grade-control ready. Undercarriage measured at about 55% remaining. Strong, straight machine from a grading contractor.",
            priceCents: 16_800_000,
            condition: "Used - Good",
            year: 2016,
            make: "Caterpillar",
            model: "D6T XL",
            hoursOrMiles: 6_120,
            hoursOrMilesUnit: "hours",
            city: "Atlanta",
            region: "GA",
            latitude: 33.7490,
            longitude: -84.3880,
            imageURLs: urls(
                "https://images.unsplash.com/photo-1781039736701-fa37dc863aa6?w=1600&q=80&auto=format&fit=crop"
            )
        ),
        Listing(
            id: UUID(uuidString: "f8d8dad5-eae5-42fb-a2e2-8027717c1a76")!,
            sellerId: nil,
            sellerDisplayName: "Queen City Equipment",
            categoryId: UUID(uuidString: "c764c8cf-acbe-4a06-9eb3-64ca4cf43537")!,
            categorySlug: "heavy-equipment",
            title: "2018 Caterpillar 320 GC Hydraulic Excavator",
            description: "2018 Caterpillar 320 GC excavator with 148 hp Cat C4.4 engine, standard boom and stick, 42-inch bucket, and hydraulic thumb. Enclosed cab with A/C, rearview camera, and Product Link telematics. Undercarriage at roughly 60%, auxiliary hydraulics plumbed. Contractor owned and maintained.",
            priceCents: 14_250_000,
            condition: "Used - Good",
            year: 2018,
            make: "Caterpillar",
            model: "320 GC",
            hoursOrMiles: 4_650,
            hoursOrMilesUnit: "hours",
            city: "Charlotte",
            region: "NC",
            latitude: 35.2271,
            longitude: -80.8431,
            imageURLs: urls(
                "https://images.unsplash.com/photo-1628645419184-26a1f2757340?w=1600&q=80&auto=format&fit=crop",
                "https://images.unsplash.com/photo-1580901369227-308f6f40bdeb?w=1600&q=80&auto=format&fit=crop"
            )
        ),
        Listing(
            id: UUID(uuidString: "f27a40cd-1939-485d-aaeb-01f5a28d6eb0")!,
            sellerId: nil,
            sellerDisplayName: "Lowcountry Marine",
            categoryId: UUID(uuidString: "0484aa03-4a1d-476a-9422-08cb64eb1b2d")!,
            categorySlug: "power-sports",
            title: "2022 Sea-Doo GTI SE 130 Personal Watercraft",
            description: "2022 Sea-Doo GTI SE 130 with Rotax 1630 ACE engine, iBR braking and reverse, touring seat, and large rear platform with reboarding ladder. Includes a galvanized dual trailer. Freshwater use only, winterized each season, under 80 hours.",
            priceCents: 1_195_000,
            condition: "Used - Excellent",
            year: 2022,
            make: "Sea-Doo",
            model: "GTI SE 130",
            hoursOrMiles: 76,
            hoursOrMilesUnit: "hours",
            city: "Charleston",
            region: "SC",
            latitude: 32.7765,
            longitude: -79.9311,
            imageURLs: urls(
                "https://images.unsplash.com/photo-1558961078-beebe6540096?w=1600&q=80&auto=format&fit=crop",
                "https://images.unsplash.com/photo-1524061508355-90afbf7fcf03?w=1600&q=80&auto=format&fit=crop"
            )
        ),
        Listing(
            id: UUID(uuidString: "015803e6-a9a6-4093-a0e4-4920d17f5098")!,
            sellerId: nil,
            sellerDisplayName: "Desert Ride Motorsports",
            categoryId: UUID(uuidString: "0484aa03-4a1d-476a-9422-08cb64eb1b2d")!,
            categorySlug: "power-sports",
            title: "2020 Yamaha YZF-R1 Sport Motorcycle",
            description: "2020 Yamaha YZF-R1, 998cc crossplane inline-four with ride modes, traction control, slide control, and quickshifter. Akrapovic slip-on exhaust, frame sliders, and tinted windscreen. Garage kept, never dropped, clean title. Both keys included.",
            priceCents: 1_429_900,
            condition: "Used - Excellent",
            year: 2020,
            make: "Yamaha",
            model: "YZF-R1",
            hoursOrMiles: 6_100,
            hoursOrMilesUnit: "miles",
            city: "Phoenix",
            region: "AZ",
            latitude: 33.4484,
            longitude: -112.0740,
            imageURLs: urls(
                "https://images.unsplash.com/photo-1568772585407-9361f9bf3a87?w=1600&q=80&auto=format&fit=crop",
                "https://images.unsplash.com/photo-1558980664-769d59546b3d?w=1600&q=80&auto=format&fit=crop"
            )
        ),
        Listing(
            id: UUID(uuidString: "e7fc5fef-be70-4f9c-ad5c-3c1c99b18238")!,
            sellerId: nil,
            sellerDisplayName: "Front Range Powersports",
            categoryId: UUID(uuidString: "0484aa03-4a1d-476a-9422-08cb64eb1b2d")!,
            categorySlug: "power-sports",
            title: "2021 Polaris Sportsman 570 EPS ATV",
            description: "2021 Polaris Sportsman 570 EPS with electronic power steering, on-demand AWD, and 2,500 lb winch. Front and rear racks, hand guards, and a rear cargo box. Adult owned, mostly used for ranch chores and trail rides. Fresh oil change and new battery.",
            priceCents: 749_900,
            condition: "Used - Excellent",
            year: 2021,
            make: "Polaris",
            model: "Sportsman 570 EPS",
            hoursOrMiles: 1_240,
            hoursOrMilesUnit: "miles",
            city: "Denver",
            region: "CO",
            latitude: 39.7392,
            longitude: -104.9903,
            imageURLs: urls(
                "https://images.unsplash.com/photo-1588673845727-d6499f7fa6ba?w=1600&q=80&auto=format&fit=crop",
                "https://images.unsplash.com/photo-1586849299926-28afb54a21f2?w=1600&q=80&auto=format&fit=crop"
            )
        )
    ]

    private static func urls(_ values: String...) -> [URL] {
        values.compactMap(URL.init(string:))
    }
}
