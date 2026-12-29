import XCTest
@testable import CharmsCore

/// Checks on the generated catalogue that ships in the app: that it loads,
/// that it keeps the invariants the app relies on, and that the searches a
/// person is most likely to type find what they mean.
final class BundledCatalogTests: XCTestCase {
    private static let loaded: (catalog: Catalog, index: SearchIndex) = {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Resources/catalog.txt")
        do {
            let catalog = try Catalog(data: Data(contentsOf: url))
            return (catalog, SearchIndex(catalog: catalog))
        } catch {
            fatalError("Resources/catalog.txt could not be loaded: \(error)")
        }
    }()

    private var catalog: Catalog { Self.loaded.catalog }
    private var index: SearchIndex { Self.loaded.index }

    // MARK: Invariants

    func testEntriesAreUniqueByScalarSequence() {
        var seen = Set<ExactString>()
        for entry in catalog.entries {
            XCTAssertTrue(seen.insert(entry.string.exact).inserted, "duplicate \(entry.string.codePointDescription)")
        }
        XCTAssertGreaterThan(catalog.entries.count, 40_000)
    }

    func testEveryEntryFitsOneKeyboardEvent() {
        // Insertion sends an entry in one event, which carries at most
        // `InsertionPolicy.maximumUnitsPerEvent` UTF-16 units.
        for entry in catalog.entries {
            XCTAssertEqual(InsertionPolicy.eventPayloads(for: entry.string).count, 1, entry.string.codePointDescription)
        }
    }

    func testEveryVariantFollowsABase() {
        for (position, entry) in catalog.entries.enumerated() where entry.kind == .variant {
            XCTAssertNotNil(catalog.base(ofVariantAt: position), entry.string.codePointDescription)
        }
    }

    func testSeedFavouritesAreAllInTheCatalogue() {
        XCTAssertEqual(SeedFavourites.items(in: catalog).map(\.string), SeedFavourites.strings)
    }

    // MARK: Searches

    /// Query, then the scalar sequence expected first.
    private static let firstResults: [(String, String)] = [
        ("arrow", "\u{2192}"), ("ar", "\u{2192}"), ("arr", "\u{2192}"), ("->", "\u{2192}"),
        ("rightwards arrow", "\u{2192}"), ("U+2192", "\u{2192}"), ("2192", "\u{2192}"),
        ("up right", "\u{2197}"), ("<=", "\u{2264}"), ("=>", "\u{21D2}"), ("!=", "\u{2260}"),
        ("check", "\u{2713}"), ("tick", "\u{2713}"), ("x", "\u{D7}"), ("times", "\u{D7}"),
        ("infinity", "\u{221E}"), ("deg", "\u{B0}"), ("tm", "\u{2122}"), ("euro", "\u{20AC}"),
        ("copyright", "\u{A9}"), ("pi", "\u{3C0}"), ("lambda", "\u{3BB}"), ("omega", "\u{3C9}"),
        ("sum", "\u{2211}"), ("sqrt", "\u{221A}"), ("approx", "\u{2248}"), ("half", "\u{BD}"),
        ("1/2", "\u{BD}"), ("plus minus", "\u{B1}"), ("divide", "\u{F7}"), ("dagger", "\u{2020}"),
        ("pilcrow", "\u{B6}"), ("section", "\u{A7}"), ("bullet", "\u{2022}"), ("ellipsis", "\u{2026}"),
        ("em dash", "\u{2014}"), ("dash", "\u{2014}"), ("quote", "\u{201C}"), ("guillemet", "\u{AB}"),
        ("nbsp", "\u{A0}"), ("zero width", "\u{200B}"),
        ("cmd", "\u{2318}"), ("command", "\u{2318}"), ("option", "\u{2325}"), ("shift", "\u{21E7}"),
        ("return", "\u{21B5}"), ("enter", "\u{21B5}"), ("tab", "\u{21E5}"), ("esc", "\u{238B}"),
        ("delete", "\u{232B}"), ("apple", "\u{F8FF}"),
        ("heart", "\u{2764}\u{FE0F}"), ("thumbs up", "\u{1F44D}"), ("100", "\u{1F4AF}"),
        ("technologist", "\u{1F9D1}\u{200D}\u{1F4BB}"), ("switzerland", "\u{1F1E8}\u{1F1ED}"),
        ("shrug", "\u{1F937}"), ("fire", "\u{1F525}"), ("party", "\u{1F389}"), ("rocket", "\u{1F680}"),
        ("coffee", "\u{2615}"), ("cafe", "\u{2615}"), ("beer", "\u{1F37A}"), ("pizza", "\u{1F355}"),
        ("thinking", "\u{1F914}"), ("sob", "\u{1F62D}"), ("joy", "\u{1F602}"), ("no", "\u{1F645}"),
        // Near misses.
        ("infinty", "\u{221E}"), ("grinnig", "\u{1F600}")
    ]

    func testCommonSearchesFindWhatTheyName() {
        for (query, expected) in Self.firstResults {
            let first = index.search(query).first?.entry.string
            XCTAssertTrue(first?.isExactly(expected) ?? false, "\(query): got \(first?.codePointDescription ?? "nothing"), want \(expected.codePointDescription)")
        }
    }

    /// Everyday words and phrases that name no character, or name one few
    /// people mean, then queries read another way, then words whose own
    /// character a curated word must not push aside.
    private static let everydayResults: [(String, String)] = [
        ("urgent", "\u{1F6A8}"), ("important", "\u{2757}"), ("approved", "\u{2705}"),
        ("deadline", "\u{23F0}"), ("thank you", "\u{1F64F}"), ("blocked", "\u{1F6AB}"),
        ("to do", "\u{2705}"), ("book", "\u{1F4D6}"), ("car", "\u{1F697}"), ("cars", "\u{1F697}"),
        ("save", "\u{1F4BE}"),
        ("heart emoji", "\u{2764}\u{FE0F}"), ("command key", "\u{2318}"),
        ("symbol for infinity", "\u{221E}"), ("rockets", "\u{1F680}"), ("celebrating", "\u{1F389}"),
        ("key board", "\u{2328}\u{FE0F}"), ("rain bow", "\u{1F308}"), ("hour glass", "\u{231B}"),
        ("crossed arrows", "\u{1F500}"), ("pi symbol", "\u{3C0}"), ("degree symbol", "\u{B0}"),
        ("slash symbol", "/"), ("at symbol", "@"), ("and sign", "&"), ("letter with", "\u{C4}"),
        ("news", "\u{1F4F0}"), ("glasses", "\u{1F453}"), ("diameter", "\u{2300}"),
        ("arrow right", "\u{2192}"), ("prescription", "\u{211E}"), ("bass clef", "\u{1D122}"),
        ("iii", "\u{2162}"), ("fire truck", "\u{1F692}")
    ]

    func testEverydayWordsFindWhatTheySuggest() {
        for (query, expected) in Self.everydayResults {
            let first = index.search(query).first?.entry.string
            XCTAssertTrue(first?.isExactly(expected) ?? false, "\(query): got \(first?.codePointDescription ?? "nothing"), want \(expected.codePointDescription)")
        }
    }

    func testCuratedWordsFindAllTheirItemsAsExactMatches() {
        // Guards the path from related.tsv and preferred.tsv to search: the
        // builder's word keys, the catalogue fields and the index's lookups
        // must agree. A full search per word is slow in a debug build, so
        // an evenly spaced sample of the words is checked.
        var items: [String: [String]] = [:]
        for entry in catalog.entries {
            for word in entry.relatedWords + entry.preferredWords {
                items[word.text, default: []].append(entry.string)
            }
        }
        XCTAssertFalse(items.isEmpty)
        let words = items.keys.sorted()
        let step = max(1, words.count / 300)
        for word in stride(from: 0, to: words.count, by: step).map({ words[$0] }) {
            let strings = items[word] ?? []
            let exact = Set(index.search(word).filter { $0.tier == .exact }.map(\.entry.string.exact))
            for string in strings where !exact.contains(string.exact) {
                XCTFail("\(word): \(string.codePointDescription) is not an exact match")
            }
        }
    }

    func testUnlistedDigitKeycapsFallBackToTheirScalars() {
        for digit in 0...9 {
            // The catalogue lists the emoji form with a variation selector.
            let text = "\(digit)\u{20E3}"
            let emoji = "\(digit)\u{FE0F}\u{20E3}"
            XCTAssertNil(catalog.index(of: text))
            let hits = index.search(text, options: SearchOptions(limit: 2))
            XCTAssertEqual(hits.map { $0.entry.string.exact }, [String(digit).exact, "\u{20E3}".exact])
            XCTAssertTrue(hits.allSatisfy { $0.tier == .literal })
            XCTAssertEqual(index.search(emoji).first?.entry.string.exact, emoji.exact)
        }
    }

    func testDigitAndMixedWordQueriesStillFindNames() {
        for query in ["1", "keycap 1", "café"] {
            let hits = index.search(query)
            XCTAssertFalse(hits.isEmpty, query)
            XCTAssertNotEqual(hits.first?.tier, .literal, query)
        }
    }

    func testExplicitCodePointGivesExactlyThatCharacter() {
        XCTAssertEqual(index.search("U+2192").map(\.entry.string), ["\u{2192}"])
        XCTAssertEqual(index.search("U+00C5").map(\.entry.string.codePointDescription), ["U+00C5"])
        XCTAssertEqual(index.search("U+212B").map(\.entry.string.codePointDescription), ["U+212B"])
    }

    func testCodePointOutsideTheCatalogueFindsNothing() {
        // `u` names the magnet exactly, which must not make it an answer
        // to a code point that is unassigned, a noncharacter or invalid.
        for query in ["U+10FFFF", "U+E0001", "U+D800", "U+110000"] {
            XCTAssertEqual(index.search(query).map(\.entry.string.codePointDescription), [], query)
        }
    }

    func testPunctuationAliasKeepsItsCharactersReachable() {
        let found = index.search("->").map(\.entry.string)
        XCTAssertEqual(found.first, "\u{2192}")
        XCTAssertTrue(found.contains("-"))
        XCTAssertTrue(found.contains(">"))
    }

    func testEmojiSearchesLeadWithEmoji() {
        for query in ["happy", "smile", "face", "cat", "dog", "tree", "laugh", "cry"] {
            let kinds = index.search(query).prefix(3).map(\.entry.kind)
            XCTAssertEqual(kinds.first, .emoji, query)
        }
    }

    func testSkinToneVariantsDoNotCrowdWordResults() {
        XCTAssertFalse(index.search("thumbs up").contains { $0.entry.kind == .variant })
        XCTAssertFalse(index.search("wave").contains { $0.entry.kind == .variant })
    }

    // MARK: Speed

    func testSearchStaysInteractive() {
        // The picker searches on the main thread at every keystroke. An
        // optimised build answers the worst of these in under 30 ms
        // (measured, Apple silicon); the bound here is loose enough for an
        // unoptimised test build on a slow runner and still catches a
        // search that has become quadratic.
        let queries = Self.firstResults.map(\.0) + Self.everydayResults.map(\.0) + ["a", "e", "s", "la", "co", "small", "letter a", "latin small letter"]
        let start = Date()
        for query in queries {
            _ = index.search(query)
        }
        XCTAssertLessThan(Date().timeIntervalSince(start), 20)
    }
}
