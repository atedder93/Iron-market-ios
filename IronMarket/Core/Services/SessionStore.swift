import Foundation
import os
import Security

protocol SessionStore: Sendable {
    func load() throws -> AuthSession?
    func save(_ session: AuthSession) throws
    func clear() throws
}

enum SessionStoreError: LocalizedError {
    case unexpectedStatus(OSStatus)
    case invalidData

    var errorDescription: String? {
        switch self {
        case .unexpectedStatus:
            return "Could not access the saved session."
        case .invalidData:
            return "The saved session could not be read."
        }
    }
}

struct KeychainSessionStore: SessionStore {
    var service: String = "com.ironmarket.IronMarket.session"
    var account: String = "supabase"

    func load() throws -> AuthSession? {
        var query = baseQuery()
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne

        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        if status == errSecItemNotFound {
            return nil
        }
        guard status == errSecSuccess else {
            throw SessionStoreError.unexpectedStatus(status)
        }
        guard let data = item as? Data else {
            throw SessionStoreError.invalidData
        }
        do {
            return try JSONDecoder().decode(AuthSession.self, from: data)
        } catch {
            throw SessionStoreError.invalidData
        }
    }

    func save(_ session: AuthSession) throws {
        let data = try JSONEncoder().encode(session)
        var query = baseQuery()
        let attributes: [String: Any] = [
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        ]

        let updateStatus = SecItemUpdate(query as CFDictionary, attributes as CFDictionary)
        if updateStatus == errSecSuccess {
            return
        }
        if updateStatus != errSecItemNotFound {
            throw SessionStoreError.unexpectedStatus(updateStatus)
        }

        query.merge(attributes) { _, new in new }
        let addStatus = SecItemAdd(query as CFDictionary, nil)
        guard addStatus == errSecSuccess else {
            throw SessionStoreError.unexpectedStatus(addStatus)
        }
    }

    func clear() throws {
        let status = SecItemDelete(baseQuery() as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw SessionStoreError.unexpectedStatus(status)
        }
    }

    private func baseQuery() -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
    }
}

final class InMemorySessionStore: SessionStore, @unchecked Sendable {
    private let lock = OSAllocatedUnfairLock<AuthSession?>(initialState: nil)

    init(session: AuthSession? = nil) {
        lock.withLock { $0 = session }
    }

    func load() throws -> AuthSession? {
        lock.withLock { $0 }
    }

    func save(_ session: AuthSession) throws {
        lock.withLock { $0 = session }
    }

    func clear() throws {
        lock.withLock { $0 = nil }
    }
}
