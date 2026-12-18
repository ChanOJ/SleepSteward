@testable import SleepStewardAppCore
import Testing

struct KnownAppBundleTests {
    @Test func aBundleIdentifierWinsOverTheName() {
        let strata = ["ai.strata.desktop"]
        #expect(KnownAppBundle.matches(name: "Strata", identifier: "ai.strata.desktop",
                                       appName: "Strata", notAppName: nil, identifiers: strata))
        // Strata Design 3D, another app of the same name.
        #expect(!KnownAppBundle.matches(name: "Strata Design 3D CX 8", identifier: "com.strata.design3dcx",
                                        appName: "Strata", notAppName: nil, identifiers: strata))
        #expect(!KnownAppBundle.matches(name: "Strata", identifier: nil,
                                        appName: "Strata", notAppName: nil, identifiers: strata))
    }

    @Test func withoutIdentifiersTheNameDecides() {
        #expect(KnownAppBundle.matches(name: "Premiere Pro 2026", identifier: "x",
                                       appName: "Premiere Pro", notAppName: nil, identifiers: []))
        #expect(!KnownAppBundle.matches(name: "Lightroom Classic", identifier: "x",
                                        appName: "Lightroom", notAppName: "Lightroom Classic", identifiers: []))
        #expect(!KnownAppBundle.matches(name: "Final Cut", identifier: "x",
                                        appName: "Premiere Pro", notAppName: nil, identifiers: []))
    }
}
