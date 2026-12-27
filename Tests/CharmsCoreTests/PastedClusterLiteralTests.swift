import XCTest
@testable import CharmsCore

/// Pasted grapheme clusters must be looked up as themselves even when their
/// base scalar is an ASCII letter or digit (keycap digits 0-9).
final class PastedClusterLiteralTests: XCTestCase {
    private static let keycapHash = "\u{23}\u{FE0F}\u{20E3}"   // #️⃣
    private static let keycapOne  = "\u{31}\u{FE0F}\u{20E3}"   // 1️⃣
    private static let half       = "\u{BD}"                   // ½

    private static let index: SearchIndex = {
        let entries = [
            CatalogEntry(string: keycapHash, kind: .emoji, rank: 1, age: UnicodeAge(major: 1, minor: 1),
                         group: "Symbols/keycap", name: "keycap: #"),
            CatalogEntry(string: keycapOne, kind: .emoji, rank: 1, age: UnicodeAge(major: 1, minor: 1),
                         group: "Symbols/keycap", name: "keycap: 1"),
            CatalogEntry(string: half, kind: .number, rank: 0, age: UnicodeAge(major: 1, minor: 1),
                         group: "Number Forms", name: "vulgar fraction one half",
                         aliases: [CatalogAlias(text: "1/2", rank: 0)])
        ]
        let header = CatalogFormat.Header(unicodeVersion: "18.0.0", emojiVersion: "18.0", cldrVersion: "49")
        return SearchIndex(catalog: Catalog(contents: CatalogFormat.Contents(header: header, entries: entries, ranges: [])))
    }()

    func testPastedKeycapWithSymbolBaseFindsItselfFirst() {
        // Positive control: passes before and after the fix.
        let hits = Self.index.search(Self.keycapHash)
        XCTAssertEqual(hits.first?.entry.string, Self.keycapHash)
        XCTAssertEqual(hits.first?.tier, .literal)
    }

    func testPastedKeycapWithDigitBaseFindsItselfFirst() {
        // Fails before the fix: the gate at SearchIndex.swift:308 demotes the
        // paste to a word search for "1" and ½ (alias "1/2") leads instead.
        let hits = Self.index.search(Self.keycapOne)
        XCTAssertEqual(hits.first?.entry.string, Self.keycapOne)
        XCTAssertEqual(hits.first?.tier, .literal)
    }
}
