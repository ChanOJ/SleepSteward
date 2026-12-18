@testable import SleepStewardAppCore
import Testing

struct KnownAppBundleTests {
    typealias Found = KnownAppBundle.Found

    @Test func aBundleIdentifierWinsOverTheName() {
        let bundles = [Found(name: "Strata Design 3D CX 8", identifier: "com.strata.design3dcx"),
                       Found(name: "Strata", identifier: "ai.strata.desktop")]
        #expect(KnownAppBundle.find(in: bundles, appName: "Strata", identifiers: ["ai.strata.desktop"]) == 1)
        #expect(KnownAppBundle.find(in: Array(bundles.prefix(1)), appName: "Strata",
                                    identifiers: ["ai.strata.desktop"]) == nil)
        #expect(KnownAppBundle.find(in: [Found(name: "Strata", identifier: nil)], appName: "Strata",
                                    identifiers: ["ai.strata.desktop"]) == nil)
    }

    @Test func anIdentifierMatchesWithAVersionAfterIt() {
        let premiere = ["com.adobe.PremierePro"]
        #expect(KnownAppBundle.find(in: [Found(name: "Adobe Premiere Pro 2026", identifier: "com.adobe.PremierePro.26")],
                                    appName: "Adobe Premiere Pro", identifiers: premiere) == 0)
        let captureOne = ["com.captureone.captureone"]
        #expect(KnownAppBundle.find(in: [Found(name: "Capture One", identifier: "com.captureone.captureone16")],
                                    appName: "Capture One", identifiers: captureOne) == 0)
        // Another app whose identifier only begins the same way is not this one.
        #expect(KnownAppBundle.find(in: [Found(name: "Amp", identifier: "com.ampcode.amp.macosbeta")],
                                    appName: "Amp", identifiers: ["com.ampcode.amp.macos"]) == nil)
    }

    @Test func theNameIsAFallbackOnlyWhenAsked() {
        let renamed = [Found(name: "Final Cut Pro", identifier: "com.apple.FinalCutApp")]
        #expect(KnownAppBundle.find(in: renamed, appName: "Final Cut Pro", identifiers: ["com.apple.FinalCut"]) == nil)
        #expect(KnownAppBundle.find(in: renamed, appName: "Final Cut Pro", identifiers: ["com.apple.FinalCut"],
                                    nameFallback: true) == 0)
        // The identifier wins over a bundle that only has the name.
        let both = [Found(name: "Final Cut Pro Trial", identifier: "x.other"),
                    Found(name: "FCP", identifier: "com.apple.FinalCut")]
        #expect(KnownAppBundle.find(in: both, appName: "Final Cut Pro", identifiers: ["com.apple.FinalCut"],
                                    nameFallback: true) == 1)
    }

    @Test func withoutIdentifiersTheNameDecides() {
        #expect(KnownAppBundle.find(in: [Found(name: "Adobe Premiere Pro 2026", identifier: "x")],
                                    appName: "Adobe Premiere Pro", identifiers: []) == 0)
        #expect(KnownAppBundle.find(in: [Found(name: "Adobe Lightroom Classic", identifier: "x")],
                                    appName: "Adobe Lightroom", notAppName: "Adobe Lightroom Classic",
                                    identifiers: []) == nil)
        #expect(KnownAppBundle.find(in: [Found(name: "Final Cut Pro", identifier: "x")],
                                    appName: "Premiere Pro", identifiers: []) == nil)
    }
}
