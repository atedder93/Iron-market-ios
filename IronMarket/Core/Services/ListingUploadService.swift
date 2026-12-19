import Foundation
import UIKit

enum ListingStoragePath {
    static let bucket = "listing-images"

    static func objectPath(userId: UUID, listingId: UUID, fileId: UUID) -> String {
        "\(userId.uuidString.lowercased())/\(listingId.uuidString.lowercased())/\(fileId.uuidString.lowercased()).jpg"
    }

    static func publicURL(baseURL: URL, userId: UUID, listingId: UUID, fileId: UUID) -> URL {
        publicURL(baseURL: baseURL, objectPath: objectPath(userId: userId, listingId: listingId, fileId: fileId))
    }

    static func publicURL(baseURL: URL, objectPath: String) -> URL {
        storageURL(baseURL: baseURL, prefix: "storage/v1/object/public/\(bucket)", objectPath: objectPath)
    }

    static func uploadURL(baseURL: URL, objectPath: String) -> URL {
        storageURL(baseURL: baseURL, prefix: "storage/v1/object/\(bucket)", objectPath: objectPath)
    }

    private static func storageURL(baseURL: URL, prefix: String, objectPath: String) -> URL {
        var components = URLComponents(url: baseURL, resolvingAgainstBaseURL: false)!
        let trimmedBase = components.path.hasSuffix("/") ? String(components.path.dropLast()) : components.path
        components.path = "\(trimmedBase)/\(prefix)/\(objectPath)"
        return components.url!
    }

    static func objectPath(fromPublicURL url: URL) -> String? {
        let marker = "/storage/v1/object/public/\(bucket)/"
        let absolute = url.absoluteString
        guard let range = absolute.range(of: marker) else { return nil }
        let path = String(absolute[range.upperBound...])
        return path.isEmpty ? nil : path
    }
}

enum ListingImageProcessor {
    static let maxDimension: CGFloat = 1_600
    static let jpegQuality: CGFloat = 0.8

    static func jpegData(from data: Data) -> Data? {
        guard let image = UIImage(data: data) else { return nil }
        return jpegData(from: image)
    }

    static func jpegData(from image: UIImage) -> Data? {
        resized(image, maxDimension: maxDimension).jpegData(compressionQuality: jpegQuality)
    }

    static func resized(_ image: UIImage, maxDimension: CGFloat) -> UIImage {
        let size = image.size
        let longest = max(size.width, size.height)
        guard longest > maxDimension, longest > 0 else { return image }

        let scale = maxDimension / longest
        let newSize = CGSize(width: (size.width * scale).rounded(), height: (size.height * scale).rounded())
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        format.opaque = true
        let renderer = UIGraphicsImageRenderer(size: newSize, format: format)
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: newSize))
        }
    }
}

protocol ListingUploadService: Sendable {
    func uploadJPEG(
        _ data: Data,
        userId: UUID,
        listingId: UUID,
        fileId: UUID
    ) async throws -> URL

    func deletePublicImage(at url: URL) async throws
}

struct SupabaseListingUploadService: ListingUploadService {
    let client: SupabaseAPIClient
    let tokens: any AuthTokenProviding

    func uploadJPEG(
        _ data: Data,
        userId: UUID,
        listingId: UUID,
        fileId: UUID
    ) async throws -> URL {
        let token = try await tokens.validAccessToken()
        let objectPath = ListingStoragePath.objectPath(userId: userId, listingId: listingId, fileId: fileId)
        let url = ListingStoragePath.uploadURL(baseURL: client.config.url, objectPath: objectPath)

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue(client.config.publishableKey, forHTTPHeaderField: "apikey")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("image/jpeg", forHTTPHeaderField: "Content-Type")
        request.httpBody = data

        _ = try await client.sendData(request)
        return ListingStoragePath.publicURL(baseURL: client.config.url, objectPath: objectPath)
    }

    func deletePublicImage(at url: URL) async throws {
        guard let objectPath = ListingStoragePath.objectPath(fromPublicURL: url) else { return }
        let token = try await tokens.validAccessToken()
        let endpoint = ListingStoragePath.uploadURL(baseURL: client.config.url, objectPath: objectPath)
        var request = URLRequest(url: endpoint)
        request.httpMethod = "DELETE"
        request.setValue(client.config.publishableKey, forHTTPHeaderField: "apikey")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        _ = try await client.sendData(request)
    }
}

final class MockListingUploadService: ListingUploadService, @unchecked Sendable {
    var uploaded: [(path: String, byteCount: Int)] = []
    var deletedURLs: [URL] = []
    var shouldFailUploads = false
    var uploadError: Error = APIError.message("Could not upload photos.")
    var baseURL = URL(string: "https://example.supabase.co")!

    func uploadJPEG(
        _ data: Data,
        userId: UUID,
        listingId: UUID,
        fileId: UUID
    ) async throws -> URL {
        if shouldFailUploads { throw uploadError }
        let path = ListingStoragePath.objectPath(userId: userId, listingId: listingId, fileId: fileId)
        uploaded.append((path, data.count))
        return ListingStoragePath.publicURL(baseURL: baseURL, objectPath: path)
    }

    func deletePublicImage(at url: URL) async throws {
        deletedURLs.append(url)
    }
}
