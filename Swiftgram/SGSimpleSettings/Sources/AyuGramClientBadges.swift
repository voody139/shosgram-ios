import Foundation
import CryptoKit
import UIKit

/// ShosGram badges. The owner seal is local; member badges are accepted only from a
/// signed GitHub manifest or from the owner-only local editor.
public struct AyuGramCustomBadge: Codable, Equatable {
    public var enabled: Bool = false
    public var symbol: String = "sparkles"
    public var emoji: String = ""
    public var shape: Int32 = 0
    public var top: String = "8E61F2"
    public var bottom: String = "C9B3FF"
    public var darkGlyph: Bool = false

    public init() {}
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.enabled = try container.decodeIfPresent(Bool.self, forKey: .enabled) ?? true
        self.symbol = try container.decodeIfPresent(String.self, forKey: .symbol) ?? "sparkles"
        self.emoji = try container.decodeIfPresent(String.self, forKey: .emoji) ?? ""
        self.shape = try container.decodeIfPresent(Int32.self, forKey: .shape) ?? 0
        self.top = try container.decodeIfPresent(String.self, forKey: .top) ?? "8E61F2"
        self.bottom = try container.decodeIfPresent(String.self, forKey: .bottom) ?? "C9B3FF"
        self.darkGlyph = try container.decodeIfPresent(Bool.self, forKey: .darkGlyph) ?? false
    }
}

private struct AyuGramBadgeManifestPayload: Codable { var schema: Int; var ownerId: String; var badges: [String: AyuGramCustomBadge]; var issuedAt: Int64 }
private struct AyuGramBadgeManifest: Codable { var payload: AyuGramBadgeManifestPayload; var signature: String }

public final class AyuGramClientBadges {
    public static let shared = AyuGramClientBadges()
    public static let didChange = Notification.Name("AyuGram.ClientBadges.didChange")
    public static let ownerId: Int64 = 8729626438
    public static let manifestURL = URL(string: "https://raw.githubusercontent.com/voody139/shosgram-badges/main/badges.json")!
    private static let manifestPublicKey = Data([215, 90, 152, 1, 130, 177, 10, 183, 213, 75, 254, 211, 201, 100, 7, 58, 14, 225, 114, 243, 218, 166, 35, 37, 175, 2, 26, 104, 247, 7, 81, 26])
    private static let channels: [String: String] = ["shosgram": "updates", "shosgramnews": "news"]
    private let lock = NSLock()
    private var activeAccount: Int64?
    private var generations: [Int64: Int64] = [:]
    private var supporters: [Int64: AyuGramCustomBadge] = [:]
    private let cacheKey = "shosgram.badges.supporters"
    private var syncing = false

    public init() { if let data = UserDefaults.standard.data(forKey: cacheKey), let stored = try? JSONDecoder().decode([String: AyuGramCustomBadge].self, from: data) { supporters = stored.reduce(into: [:]) { if let id = Int64($1.key), Self.valid(id) { $0[id] = $1.value } } } }
    public static func valid(_ id: Int64) -> Bool { id > 0 && id <= 4503599627370495 }
    private static func raw(_ packed: Int64) -> Int64 { guard packed > 0 else { return packed }; let value = UInt64(bitPattern: packed); return Int64(((value >> 35) << 32) | (value & 0xffffffff)) }
    public func isOwner(_ id: Int64) -> Bool { Self.raw(id) == Self.ownerId }
    public func canManage(_ id: Int64) -> Bool { isOwner(id) }
    public func badge(peerId packed: Int64) -> String? { guard Self.valid(packed) else { return nil }; let id = Self.raw(packed); if id == Self.ownerId { return "owner" }; lock.lock(); defer { lock.unlock() }; return supporters[id] == nil ? nil : "supporter" }
    public func badge(peerId: Int64, username: String?) -> String? { if let username, let kind = Self.channels[username.lowercased()] { return kind }; return badge(peerId: peerId) }
    public func supporterBadge(peerId: Int64) -> AyuGramCustomBadge? { lock.lock(); defer { lock.unlock() }; return supporters[Self.raw(peerId)] }
    public func generation(peerId: Int64) -> Int64 { lock.lock(); defer { lock.unlock() }; return generations[Self.raw(peerId)] ?? 0 }
    public func observe(peerId: Int64, accountId: Int64) {}
    public func setActiveAccount(_ id: Int64?) { let next = id.flatMap { Self.valid($0) ? Self.raw($0) : nil }; lock.lock(); guard activeAccount != next else { lock.unlock(); return }; let changed = [activeAccount, next].compactMap { $0 }; activeAccount = next; for id in changed { generations[id, default: 0] += 1 }; lock.unlock(); postChange(changed); refresh() }
    public func setForeground(_ value: Bool) { if value { refresh() } }
    public func touch(rawPeerIds: [Int64]) { let ids = Array(Set(rawPeerIds.filter { Self.valid($0) })); guard !ids.isEmpty else { return }; lock.lock(); for id in ids { generations[id, default: 0] += 1 }; lock.unlock(); postChange(ids) }
    private func postChange(_ ids: [Int64]) { DispatchQueue.main.async { NotificationCenter.default.post(name: Self.didChange, object: self, userInfo: ["peerIds": ids]) } }
    private func apply(_ updated: [Int64: AyuGramCustomBadge]) { let clean = updated.filter { Self.valid($0.key) && $0.value.enabled }; lock.lock(); var changed: [Int64] = []; for id in Set(supporters.keys).union(clean.keys) where supporters[id] != clean[id] { changed.append(id); generations[id, default: 0] += 1 }; supporters = clean; lock.unlock(); if let data = try? JSONEncoder().encode(clean.reduce(into: [String: AyuGramCustomBadge]()) { $0[String($1.key)] = $1.value }) { UserDefaults.standard.set(data, forKey: cacheKey) }; if !changed.isEmpty { postChange(changed) } }
    public var refreshHandler: ((Bool) -> Void)?
    public func refresh(force: Bool = false) { refreshHandler?(force); syncManifest(force: force) }
    public func replaceSupporters(_ updated: [Int64: AyuGramCustomBadge]) { apply(updated) }
    public func setSupporter(_ id: Int64, badge: AyuGramCustomBadge) { guard Self.valid(id), activeAccount.map(canManage) == true else { return }; lock.lock(); var updated = supporters; lock.unlock(); updated[id] = badge; apply(updated) }
    private func syncManifest(force: Bool) { lock.lock(); guard !syncing else { lock.unlock(); return }; syncing = true; lock.unlock(); var request = URLRequest(url: Self.manifestURL, cachePolicy: force ? .reloadIgnoringLocalCacheData : .useProtocolCachePolicy, timeoutInterval: 20); request.setValue("application/json", forHTTPHeaderField: "Accept"); URLSession.shared.dataTask(with: request) { [weak self] data, response, _ in defer { self?.lock.lock(); self?.syncing = false; self?.lock.unlock() }; guard let self, let data, (response as? HTTPURLResponse)?.statusCode == 200, let manifest = try? JSONDecoder().decode(AyuGramBadgeManifest.self, from: data), verify(manifest) else { return }; apply(manifest.payload.badges.reduce(into: [:]) { if let id = Int64($1.key), Self.valid(id), $1.value.enabled { $0[id] = $1.value } }) }.resume() }
    private func verify(_ manifest: AyuGramBadgeManifest) -> Bool { guard manifest.payload.schema == 1, manifest.payload.ownerId == String(Self.ownerId), let signature = Data(base64Encoded: manifest.signature), let key = try? Curve25519.Signing.PublicKey(rawRepresentation: Self.manifestPublicKey), let payload = try? canonicalData(manifest.payload) else { return false }; return key.isValidSignature(signature, for: payload) }
    private static func canonicalData(_ payload: AyuGramBadgeManifestPayload) throws -> Data { let encoder = JSONEncoder(); encoder.outputFormatting = [.sortedKeys]; return try encoder.encode(payload) }
}

private func ayuGramBadgeColor(_ value: String) -> UIColor { guard value.count == 6, let n = UInt32(value, radix: 16) else { return .systemPurple }; return UIColor(red: CGFloat((n >> 16) & 0xff) / 255, green: CGFloat((n >> 8) & 0xff) / 255, blue: CGFloat(n & 0xff) / 255, alpha: 1) }
public func ayuGramCustomBadgeImage(_ badge: AyuGramCustomBadge, size: CGFloat) -> UIImage? { let renderer = UIGraphicsImageRenderer(size: CGSize(width: size, height: size)); return renderer.image { context in let rect = CGRect(x: 0, y: 0, width: size, height: size); let path = UIBezierPath(roundedRect: rect, cornerRadius: size * 0.28); let colors = [ayuGramBadgeColor(badge.top).cgColor, ayuGramBadgeColor(badge.bottom).cgColor] as CFArray; let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0, 1])!; context.cgContext.addPath(path.cgPath); context.cgContext.clip(); context.cgContext.drawLinearGradient(gradient, start: .zero, end: CGPoint(x: size, y: size), options: []); if !badge.emoji.isEmpty { (badge.emoji as NSString).draw(in: rect, withAttributes: [.font: UIFont.systemFont(ofSize: size * 0.48), .foregroundColor: badge.darkGlyph ? UIColor.black : UIColor.white]) } else if let glyph = UIImage(systemName: badge.symbol) { glyph.withTintColor(badge.darkGlyph ? .black : .white, renderingMode: .alwaysOriginal).draw(in: rect.insetBy(dx: size * 0.23, dy: size * 0.23)) } } }
