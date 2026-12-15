// Copyright (c) 2026 Bates LLC. All rights reserved.

import Foundation

/// `--selftest-bootstrap`: which wrapper template Setup falls back to when the pinned one has been
/// taken down upstream (#99: Template-1.0.11 was deleted and every fresh Setup died on a 404).
///
/// - The newest `Template-<version>.tar.xz` wins, compared as numbers (1.0.100 over 1.0.31).
/// - Only Sikarugir's own release downloads are used; look-alike names and hosts are ignored.
/// - A listing with no usable template gives nothing, so Setup reports the original 404.
///
/// Reads and writes nothing.
extension Headless {
    @MainActor static func runBootstrapSelfTest() -> Never {
        var results: [(String, Bool)] = []
        func check(_ name: String, _ ok: Bool) { results.append((name, ok)) }

        let base = "https://github.com/Sikarugir-App/Template/releases/download/v1.0/"
        func asset(_ name: String, size: Int = 100, url: String? = nil) -> [String: Any] {
            ["name": name, "size": size, "browser_download_url": url ?? base + name]
        }

        // Upstream's listing as it stands (2026-12-15): 1.0.11 is gone, 1.0.30 and 1.0.31 remain.
        let live: [String: Any] = ["assets": [asset("Template-1.0.30.tar.xz", size: 93_918_968),
                                              asset("Template-1.0.31.tar.xz", size: 103_184_164)]]
        let pick = Bootstrap.newestTemplate(fromAPI: live)
        check("the newest published template: \(pick?.version ?? "none")", pick?.version == "1.0.31")
        check("its size comes from the listing", pick?.bytes == 103_184_164)
        check("its URL is the pinned one's",
              pick?.url == Bootstrap.Asset.template.url && pick?.bytes == Bootstrap.Asset.template.bytes)

        let numeric: [String: Any] = ["assets": [asset("Template-1.0.31.tar.xz"), asset("Template-1.0.100.tar.xz"),
                                                 asset("Template-1.0.9.tar.xz")]]
        check("versions compare as numbers", Bootstrap.newestTemplate(fromAPI: numeric)?.version == "1.0.100")

        let noise: [String: Any] = ["assets": [asset("Template-1.0.40.tar.xz.sig"), asset("Template-1.0.40.zip"),
                                               asset("Wrapper-1.0.40.tar.xz"), asset("Template-1.0.20.tar.xz")]]
        check("only Template-<version>.tar.xz counts", Bootstrap.newestTemplate(fromAPI: noise)?.version == "1.0.20")

        let foreign: [String: Any] = ["assets": [
            asset("Template-9.9.9.tar.xz", url: "https://evil.example/Sikarugir-App/Template/releases/download/v1.0/Template-9.9.9.tar.xz"),
            asset("Template-9.9.8.tar.xz", url: "https://github.com/evil/Wrapper/releases/download/v1.0/Template-9.9.8.tar.xz"),
            asset("Template-9.9.7.tar.xz", url: "http://github.com/Sikarugir-App/Wrapper/releases/download/v1.0/Template-9.9.7.tar.xz"),
            asset("Template-1.0.5.tar.xz")]]
        check("other hosts, repos and plain http are ignored", Bootstrap.newestTemplate(fromAPI: foreign)?.version == "1.0.5")

        check("the repo's old name (Wrapper) still counts",
              Bootstrap.newestTemplate(fromAPI: ["assets": [asset("Template-1.0.7.tar.xz",
                  url: "https://github.com/Sikarugir-App/Wrapper/releases/download/v1.0/Template-1.0.7.tar.xz")]])?.version == "1.0.7")
        check("an empty size is ignored", Bootstrap.newestTemplate(fromAPI: ["assets": [asset("Template-1.0.50.tar.xz", size: 0)]]) == nil)
        check("no assets gives nothing", Bootstrap.newestTemplate(fromAPI: [:]) == nil)

        let gone = Bootstrap.HTTPStatus(code: 404, label: "wrapper template")
        check("a 404 is 'gone' and says so", gone.isGone && (gone.errorDescription ?? "").contains("taken down"))
        let busy = Bootstrap.HTTPStatus(code: 503, label: "wrapper template")
        check("a 503 is not 'gone' and still points at the connection",
              !busy.isGone && (busy.errorDescription ?? "").contains("internet connection"))

        var failed = 0
        for (name, ok) in results {
            print("\(ok ? "PASS" : "FAIL")  \(name)")
            if !ok { failed += 1 }
        }
        print("\(results.count - failed)/\(results.count) passed")
        exit(failed == 0 ? 0 : 1)
    }
}
