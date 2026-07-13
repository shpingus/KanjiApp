import Foundation

nonisolated struct KanjiReferenceSource: Codable, Equatable, Sendable {
    let name: String
    let fileVersion: String?
    let databaseVersion: String?
    let dateOfCreation: String?
    let licence: String
    let attribution: String
}

nonisolated struct KanjiReference: Codable, Equatable, Identifiable, Sendable {
    let character: String
    let grade: Int
    let strokeCount: Int?
    let frequency: Int?
    let legacyJLPT: Int?
    let onReadings: [String]
    let kunReadings: [String]
    let meanings: [String]

    var id: String { character }
}

nonisolated struct KanjiReferenceDocument: Codable, Equatable, Sendable {
    let schemaVersion: Int
    let source: KanjiReferenceSource
    let entryCount: Int
    let entries: [KanjiReference]
}

nonisolated struct KanjiStrokeIndexEntry: Sendable {
    let firstStroke: Int
    let strokeCount: Int
}

/// An indexed, fixed-point representation of the KanjiVG centre lines.
///
/// The database decodes only the requested kanji into `Double` coordinates.
/// Keeping the packed payload intact avoids eagerly allocating 22,366 Swift
/// arrays during launch while preserving every ordered stroke offline.
nonisolated struct KanjiStrokeLibrary: Sendable {
    private static let magic: [UInt8] = [0x4B, 0x58, 0x53, 0x54] // KXST
    private static let headerByteCount = 16
    private static let indexEntryByteCount = 12
    private static let pointByteCount = 4
    private static let quantizationMaximum = 65_535.0

    private let payload: Data
    private let payloadOffset: Int
    private let indexByKanji: [String: KanjiStrokeIndexEntry]

    let schemaVersion: Int
    let pointsPerStroke: Int
    let entryCount: Int
    let totalStrokeCount: Int

    init(data: Data) throws {
        guard data.count >= Self.headerByteCount,
              Array(data.prefix(4)) == Self.magic
        else {
            throw OfflineKanjiLibraryError.malformedStrokeLibrary
        }

        let version = Int(try Self.uint16(in: data, at: 4))
        let pointCount = Int(try Self.uint16(in: data, at: 6))
        let entryCount = Int(try Self.uint32(in: data, at: 8))
        let totalStrokeCount = Int(try Self.uint32(in: data, at: 12))
        let indexEnd = Self.headerByteCount + entryCount * Self.indexEntryByteCount
        let expectedPayloadBytes = totalStrokeCount * pointCount * Self.pointByteCount

        guard version == 1,
              pointCount >= 2,
              entryCount == OfflineKanjiLibrary.joyoKanjiCount,
              indexEnd <= data.count,
              expectedPayloadBytes == data.count - indexEnd
        else {
            throw OfflineKanjiLibraryError.malformedStrokeLibrary
        }

        var indexByKanji: [String: KanjiStrokeIndexEntry] = [:]
        var priorScalar: UInt32 = 0
        var countedStrokes = 0
        for index in 0..<entryCount {
            let offset = Self.headerByteCount + index * Self.indexEntryByteCount
            let scalar = try Self.uint32(in: data, at: offset)
            let firstStroke = Int(try Self.uint32(in: data, at: offset + 4))
            let strokeCount = Int(data[offset + 8])
            guard let unicodeScalar = UnicodeScalar(scalar),
                  scalar > priorScalar,
                  strokeCount > 0,
                  firstStroke == countedStrokes,
                  firstStroke + strokeCount <= totalStrokeCount
            else {
                throw OfflineKanjiLibraryError.malformedStrokeLibrary
            }
            indexByKanji[String(unicodeScalar)] = KanjiStrokeIndexEntry(
                firstStroke: firstStroke,
                strokeCount: strokeCount
            )
            priorScalar = scalar
            countedStrokes += strokeCount
        }

        guard indexByKanji.count == entryCount, countedStrokes == totalStrokeCount else {
            throw OfflineKanjiLibraryError.malformedStrokeLibrary
        }

        self.payload = data
        self.payloadOffset = indexEnd
        self.indexByKanji = indexByKanji
        self.schemaVersion = version
        self.pointsPerStroke = pointCount
        self.entryCount = entryCount
        self.totalStrokeCount = totalStrokeCount
    }

    func strokeCount(for kanji: String) -> Int? {
        indexByKanji[kanji]?.strokeCount
    }

    func templates(for kanji: String, hints: [String] = []) -> [StrokeTemplate]? {
        guard let entry = indexByKanji[kanji] else { return nil }
        return (0..<entry.strokeCount).map { strokeIndex in
            let offset = payloadOffset + (entry.firstStroke + strokeIndex) * pointsPerStroke * Self.pointByteCount
            let points = (0..<pointsPerStroke).map { pointIndex -> NormalizedPoint in
                let pointOffset = offset + pointIndex * Self.pointByteCount
                let x = Double(Self.uint16Unchecked(in: payload, at: pointOffset)) / Self.quantizationMaximum
                let y = Double(Self.uint16Unchecked(in: payload, at: pointOffset + 2)) / Self.quantizationMaximum
                return NormalizedPoint(x: x, y: y)
            }
            return StrokeTemplate(
                id: strokeIndex + 1,
                points: points,
                hint: hints.indices.contains(strokeIndex)
                    ? hints[strokeIndex]
                    : "Follow the numbered guide from start to finish."
            )
        }
    }

    private static func uint16(in data: Data, at offset: Int) throws -> UInt16 {
        guard offset >= 0, offset + 2 <= data.count else {
            throw OfflineKanjiLibraryError.malformedStrokeLibrary
        }
        return uint16Unchecked(in: data, at: offset)
    }

    private static func uint16Unchecked(in data: Data, at offset: Int) -> UInt16 {
        UInt16(data[offset]) | (UInt16(data[offset + 1]) << 8)
    }

    private static func uint32(in data: Data, at offset: Int) throws -> UInt32 {
        guard offset >= 0, offset + 4 <= data.count else {
            throw OfflineKanjiLibraryError.malformedStrokeLibrary
        }
        return UInt32(data[offset])
            | (UInt32(data[offset + 1]) << 8)
            | (UInt32(data[offset + 2]) << 16)
            | (UInt32(data[offset + 3]) << 24)
    }
}

nonisolated enum OfflineKanjiLibraryError: LocalizedError, Equatable {
    case missingResource
    case countMismatch(expected: Int, actual: Int)
    case missingStrokeLibrary
    case malformedStrokeLibrary

    var errorDescription: String? {
        switch self {
        case .missingResource: "The bundled kanji reference library is missing."
        case .countMismatch(let expected, let actual): "Expected \(expected) kanji records, found \(actual)."
        case .missingStrokeLibrary: "The bundled kanji stroke library is missing."
        case .malformedStrokeLibrary: "The bundled kanji stroke library is invalid."
        }
    }
}

nonisolated enum OfflineKanjiLibrary {
    static let joyoKanjiCount = 2_136
    static let totalStrokeCount = 22_366

    static func load(from url: URL) throws -> KanjiReferenceDocument {
        let document = try JSONDecoder().decode(KanjiReferenceDocument.self, from: Data(contentsOf: url))
        guard document.entryCount == joyoKanjiCount, document.entries.count == joyoKanjiCount else {
            throw OfflineKanjiLibraryError.countMismatch(expected: joyoKanjiCount, actual: document.entries.count)
        }
        return document
    }

    static func bundledLibraryURL(in bundle: Bundle = .main) -> URL? {
        bundle.url(forResource: "kanji_reference", withExtension: "json", subdirectory: "ReferenceData")
            ?? bundle.url(forResource: "kanji_reference", withExtension: "json")
    }

    static func loadStrokeLibrary(from url: URL) throws -> KanjiStrokeLibrary {
        let library = try KanjiStrokeLibrary(data: Data(contentsOf: url))
        guard library.entryCount == joyoKanjiCount, library.totalStrokeCount == totalStrokeCount else {
            throw OfflineKanjiLibraryError.malformedStrokeLibrary
        }
        return library
    }

    static func bundledStrokeLibraryURL(in bundle: Bundle = .main) -> URL? {
        bundle.url(forResource: "kanji_strokes", withExtension: "bin", subdirectory: "ReferenceData")
            ?? bundle.url(forResource: "kanji_strokes", withExtension: "bin")
    }
}

@MainActor
final class PreloadedKanjiLibrary {
    static let shared = PreloadedKanjiLibrary()

    private let referencesByCharacter: [String: KanjiReference]
    private let strokeLibrary: KanjiStrokeLibrary?
    private(set) var source: KanjiReferenceSource?

    private init(bundle: Bundle = .main) {
        if let strokeURL = OfflineKanjiLibrary.bundledStrokeLibraryURL(in: bundle),
           let library = try? OfflineKanjiLibrary.loadStrokeLibrary(from: strokeURL) {
            strokeLibrary = library
        } else {
            strokeLibrary = nil
        }

        guard let url = OfflineKanjiLibrary.bundledLibraryURL(in: bundle),
              let document = try? OfflineKanjiLibrary.load(from: url)
        else {
            referencesByCharacter = [:]
            source = nil
            return
        }
        referencesByCharacter = Dictionary(uniqueKeysWithValues: document.entries.map { ($0.character, $0) })
        source = document.source
    }

    var count: Int { referencesByCharacter.count }
    var hasStrokeLibrary: Bool { strokeLibrary != nil }

    func reference(for kanji: String) -> KanjiReference? {
        referencesByCharacter[kanji]
    }

    func strokeTemplates(for kanji: String, hints: [String]) -> [StrokeTemplate]? {
        strokeLibrary?.templates(for: kanji, hints: hints)
    }

    static func preload() {
        _ = shared.count
    }
}
