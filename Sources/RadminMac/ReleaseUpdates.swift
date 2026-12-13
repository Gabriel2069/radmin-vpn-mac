// SPDX-License-Identifier: GPL-3.0-only
import AppKit
import Combine
import Foundation

/// Read-only release discovery. Never downloads or executes release assets.
/// Installation requires a separately authenticated, persistent signing identity.
@MainActor
final class ReleaseUpdates: ObservableObject {
    @Published private(set) var status = "Nenhuma verificação realizada."
    @Published private(set) var available = false
    @Published private(set) var checking = false
    private let repository = "https://github.com/Gabriel2069/radmin-vpn-mac/releases"
    private let endpoint = URL(string: "https://api.github.com/repos/Gabriel2069/radmin-vpn-mac/releases/latest")!
    private struct Release: Decodable {
        let tag_name: String
        let draft: Bool
        let prerelease: Bool
    }

    func checkIfDue() async {
        let defaults = UserDefaults.standard
        guard defaults.object(forKey: "automaticReleaseChecks") as? Bool ?? true else { return }
        guard Date().timeIntervalSince1970 - defaults.double(forKey: "lastReleaseCheck") >= 86_400 else { return }
        await check()
    }

    func check() async {
        guard !checking else { return }
        checking = true
        defer { checking = false }
        status = "Buscando atualizações…"
        let config = URLSessionConfiguration.ephemeral
        config.httpShouldSetCookies = false
        config.httpCookieStorage = nil
        config.urlCredentialStorage = nil
        config.timeoutIntervalForRequest = 10
        config.timeoutIntervalForResource = 15
        let session = URLSession(configuration: config)
        defer { session.finishTasksAndInvalidate() }
        do {
            var request = URLRequest(url: endpoint)
            request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
            let (data, response) = try await session.data(for: request)
            guard let http = response as? HTTPURLResponse,
                  http.url?.scheme == "https", http.url?.host == "api.github.com" else {
                throw URLError(.badServerResponse)
            }
            if http.statusCode == 404 {
                available = false
                status = "Nenhuma versão publicada no fork."
                UserDefaults.standard.set(Date().timeIntervalSince1970, forKey: "lastReleaseCheck")
                return
            }
            guard http.statusCode == 200, data.count <= 1_048_576 else { throw URLError(.badServerResponse) }
            let release = try JSONDecoder().decode(Release.self, from: data)
            let current = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0.3.6"
            guard !release.draft, !release.prerelease,
                  let latest = Self.version(release.tag_name), let installed = Self.version(current) else {
                throw URLError(.cannotParseResponse)
            }
            available = installed.lexicographicallyPrecedes(latest)
            status = available ? "Versão \(release.tag_name) disponível." : "Você está usando a versão mais recente."
            UserDefaults.standard.set(Date().timeIntervalSince1970, forKey: "lastReleaseCheck")
        } catch {
            status = "Não foi possível consultar as versões. Tente novamente."
        }
    }

    func openReleases() {
        if let url = URL(string: repository) { NSWorkspace.shared.open(url) }
    }

    private static func version(_ tag: String) -> [Int]? {
        let value = tag.hasPrefix("v") ? String(tag.dropFirst()) : tag
        let parts = value.split(separator: ".", omittingEmptySubsequences: false)
        guard parts.count == 3, parts.allSatisfy({ !$0.isEmpty && $0.utf8.allSatisfy { (48...57).contains($0) } }) else { return nil }
        let numbers = parts.compactMap { Int($0) }
        return numbers.count == 3 ? numbers : nil
    }
}
