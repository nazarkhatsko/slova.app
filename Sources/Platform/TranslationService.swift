import Foundation
import Observation
import Core
import Translation

extension LanguagePair {
    /// The Apple Translation session configuration for this pair.
    public var configuration: TranslationSession.Configuration {
        .init(source: Locale.Language(identifier: source), target: Locale.Language(identifier: target))
    }
}

/// What Apple's on-device translator can do on this Mac.
@MainActor
@Observable
public final class TranslationService {
    /// Languages Apple Translation supports (codes), sorted by name.
    public private(set) var supportedLanguages: [String] = Languages.sorted(Languages.fallback)
    /// A pair the user needs to download before auto-translation works (shown as a banner).
    public var pendingDownload: LanguagePair?

    @ObservationIgnored private var cache: [LanguagePair: LanguageAvailability.Status] = [:]
    @ObservationIgnored private let fixedStatus: LanguageAvailability.Status?

    /// - Parameter fixedStatus: report this status for every pair and keep the fallback languages
    ///   (screenshots must not depend on what this Mac has installed).
    public init(fixedStatus: LanguageAvailability.Status? = nil) {
        self.fixedStatus = fixedStatus
    }

    public func loadSupportedLanguages() async {
        guard fixedStatus == nil else { return }
        let codes = await LanguageAvailability().supportedLanguages.map(Languages.code(for:))
        if !codes.isEmpty { supportedLanguages = Languages.sorted(codes) }
    }

    /// The status already known without asking the system (installed pairs, or the fixed status).
    public func knownStatus(for pair: LanguagePair) -> LanguageAvailability.Status? {
        fixedStatus ?? cache[pair]
    }

    /// Whether the pair can be translated here. Installed pairs are cached; others are asked again.
    public func status(for pair: LanguagePair, refresh: Bool = false) async -> LanguageAvailability.Status {
        if let fixedStatus { return fixedStatus }
        if !refresh, let cached = cache[pair], cached == .installed { return cached }
        let status = await LanguageAvailability().status(
            from: Locale.Language(identifier: pair.source), to: Locale.Language(identifier: pair.target))
        cache[pair] = status
        if status == .installed, pendingDownload == pair { pendingDownload = nil }
        return status
    }

    /// Offers the pack for `pair` (as a banner) if it can be downloaded.
    public func offerDownloadIfNeeded(for pair: LanguagePair) async {
        guard pendingDownload == nil else { return }
        if await status(for: pair) == .supported { pendingDownload = pair }
    }
}
