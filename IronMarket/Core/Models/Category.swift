import Foundation

struct Category: Identifiable, Hashable, Codable, Sendable {
    let id: UUID
    let slug: String
    let name: String
    let parentId: UUID?
    let iconName: String?
    let sortOrder: Int

    enum CodingKeys: String, CodingKey {
        case id, slug, name
        case parentId = "parent_id"
        case iconName = "icon_name"
        case sortOrder = "sort_order"
    }

    static let seeded: [Category] = [
        Category(
            id: UUID(uuidString: "491eb5b0-8445-4719-879d-18bb46844a72")!,
            slug: "vehicles",
            name: "Vehicles",
            parentId: nil,
            iconName: "car.fill",
            sortOrder: 1
        ),
        Category(
            id: UUID(uuidString: "815bc8e3-9187-4136-b5f5-1ade05320f41")!,
            slug: "machinery",
            name: "Machinery",
            parentId: nil,
            iconName: "gearshape.2.fill",
            sortOrder: 2
        ),
        Category(
            id: UUID(uuidString: "c764c8cf-acbe-4a06-9eb3-64ca4cf43537")!,
            slug: "heavy-equipment",
            name: "Heavy Equipment",
            parentId: nil,
            iconName: "truck.box.fill",
            sortOrder: 3
        ),
        Category(
            id: UUID(uuidString: "0484aa03-4a1d-476a-9422-08cb64eb1b2d")!,
            slug: "power-sports",
            name: "Power Sports",
            parentId: nil,
            iconName: "bolt.car.fill",
            sortOrder: 4
        )
    ]
}
