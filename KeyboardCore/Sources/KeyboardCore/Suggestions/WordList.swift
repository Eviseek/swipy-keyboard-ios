import Foundation

/// A word list file (format v1, see `scripts/build-wordlist.py`), read memory-mapped.
/// Nothing is copied into Swift collections: lookups read the mapped bytes directly.
public nonisolated final class WordList: Sendable {
    public enum LoadError: Error, Sendable, Equatable {
        case tooSmall
        case badMagic
        case unsupportedVersion(Int)
        case inconsistentSize
    }

    private static let headerSize = 32
    private static let recordSize = 16
    private static let magic: [UInt8] = Array("SWWL".utf8)
    private static let locale = Locale(identifier: "en")

    private let data: Data
    private let wordCount: Int
    private let recordsOffset: Int
    private let stringsOffset: Int
    private let followersOffset: Int
    private let sentenceStartFollowersStart: Int
    private let sentenceStartFollowersCount: Int

    public init(contentsOf url: URL) throws {
        let data = try Data(contentsOf: url, options: .alwaysMapped)
        guard data.count >= Self.headerSize else { throw LoadError.tooSmall }
        guard Array(data.prefix(4)) == Self.magic else { throw LoadError.badMagic }
        let fields = (1 ... 7).map { Self.readUInt32(data, at: $0 * 4) }
        guard fields[0] == 1 else { throw LoadError.unsupportedVersion(fields[0]) }

        let count = fields[1]
        let records = fields[2]
        let strings = fields[3]
        let followers = fields[4]
        let startFirst = fields[5]
        let startCount = fields[6]
        let followerSlots = (data.count - followers) / 4
        let isConsistent = records >= Self.headerSize
            && records + count * Self.recordSize <= strings
            && strings <= followers
            && followers <= data.count
            && startFirst + startCount <= followerSlots
        guard isConsistent else { throw LoadError.inconsistentSize }

        self.data = data
        wordCount = count
        recordsOffset = records
        stringsOffset = strings
        followersOffset = followers
        sentenceStartFollowersStart = startFirst
        sentenceStartFollowersCount = startCount
    }

    /// Words starting with `prefix` (ignoring case and diacritics), best frequency first.
    public func completions(prefix: String, limit: Int) -> [ScoredWord] {
        guard limit > 0 else { return [] }
        let key = Array(Folding.fold(prefix, locale: Self.locale).utf8)
        let range = lowerBound(key, prefixOnly: true) ..< upperBound(key, prefixOnly: true)
        var best: [(index: Int, frequency: Int)] = []
        for index in range {
            let frequency = frequencyByte(at: index)
            if best.count == limit, frequency <= best[limit - 1].frequency { continue }
            let position = best.firstIndex { $0.frequency < frequency } ?? best.count
            best.insert((index, frequency), at: position)
            if best.count > limit { best.removeLast() }
        }
        return best.map { scoredWord(at: $0.index) }
    }

    /// Likely next words after `previous`, best pair score first.
    public func followers(of previous: PreviousWord) -> [(word: ScoredWord, pairScore: Int)] {
        followerEntries(of: previous).compactMap { entry in
            guard entry.index < wordCount else { return nil }
            return (scoredWord(at: entry.index), entry.score)
        }
    }

    public func frequency(of word: String) -> Int? {
        recordIndex(of: word).map(frequencyByte(at:))
    }

    /// The record `recordIndex(of:)` picks for `word`, with its display form and frequency.
    public func word(_ word: String) -> ScoredWord? {
        recordIndex(of: word).map(scoredWord(at:))
    }

    /// Every record whose folded form is exactly `folded` (`dobre` gives both `dobře` and `dobré`).
    public func words(matchingFolded folded: String) -> [ScoredWord] {
        let key = Array(folded.utf8)
        return (lowerBound(key, prefixOnly: false) ..< upperBound(key, prefixOnly: false)).map(scoredWord(at:))
    }

    public func pairScore(previous: PreviousWord, word: String) -> Int? {
        guard let target = recordIndex(of: word) else { return nil }
        return followerEntries(of: previous).first { $0.index == target }?.score
    }
}

// MARK: - Records

nonisolated private extension WordList {
    static func readUInt32(_ data: Data, at offset: Int) -> Int {
        guard offset >= 0, offset + 4 <= data.count else { return 0 }
        return data.withUnsafeBytes {
            Int(UInt32(littleEndian: $0.loadUnaligned(fromByteOffset: offset, as: UInt32.self)))
        }
    }

    func readUInt32(at offset: Int) -> Int {
        Self.readUInt32(data, at: offset)
    }

    func readUInt8(at offset: Int) -> Int {
        guard offset >= 0, offset < data.count else { return 0 }
        return data.withUnsafeBytes { Int($0.load(fromByteOffset: offset, as: UInt8.self)) }
    }

    func recordOffset(_ index: Int) -> Int {
        recordsOffset + index * Self.recordSize
    }

    func frequencyByte(at index: Int) -> Int {
        readUInt8(at: recordOffset(index) + 10)
    }

    func scoredWord(at index: Int) -> ScoredWord {
        let record = recordOffset(index)
        let start = stringsOffset + readUInt32(at: record + 4)
        let length = readUInt8(at: record + 9)
        return ScoredWord(word: string(start: start, length: length), frequency: frequencyByte(at: index))
    }

    func string(start: Int, length: Int) -> String {
        guard start >= 0, length >= 0, start + length <= data.count else { return "" }
        return data.withUnsafeBytes { String(decoding: $0[start ..< start + length], as: UTF8.self) }
    }

    func followerEntries(of previous: PreviousWord) -> [(index: Int, score: Int)] {
        let start: Int
        let count: Int
        switch previous {
        case .sentenceStart:
            start = sentenceStartFollowersStart
            count = sentenceStartFollowersCount
        case .word(let word):
            guard let index = recordIndex(of: word) else { return [] }
            let record = recordOffset(index)
            start = readUInt32(at: record + 12)
            count = readUInt8(at: record + 11)
        }
        let slots = (data.count - followersOffset) / 4
        guard start + count <= slots else { return [] }
        return (0 ..< count).map { offset in
            let entry = readUInt32(at: followersOffset + 4 * (start + offset))
            return (entry >> 8, entry & 0xFF)
        }
    }
}

// MARK: - Search

nonisolated private extension WordList {
    /// Compares the record's folded form with `key`. With `prefixOnly`, a record that starts with `key` is equal.
    func compare(_ index: Int, to key: [UInt8], prefixOnly: Bool) -> Int {
        let record = recordOffset(index)
        let start = stringsOffset + readUInt32(at: record)
        let length = readUInt8(at: record + 8)
        guard start >= 0, start + length <= data.count else { return -1 }
        return data.withUnsafeBytes { buffer in
            let folded = buffer[start ..< start + length]
            for (byte, wanted) in zip(folded, key) where byte != wanted {
                return byte < wanted ? -1 : 1
            }
            if folded.count >= key.count { return prefixOnly || folded.count == key.count ? 0 : 1 }
            return -1
        }
    }

    /// The first record that is not smaller than `key`.
    func lowerBound(_ key: [UInt8], prefixOnly: Bool) -> Int {
        firstIndex { compare($0, to: key, prefixOnly: prefixOnly) >= 0 }
    }

    /// The first record that is larger than `key`.
    func upperBound(_ key: [UInt8], prefixOnly: Bool) -> Int {
        firstIndex { compare($0, to: key, prefixOnly: prefixOnly) > 0 }
    }

    /// Binary search over the sorted records for the first index where `isAtOrAfter` holds.
    func firstIndex(where isAtOrAfter: (Int) -> Bool) -> Int {
        var low = 0
        var high = wordCount
        while low < high {
            let middle = (low + high) / 2
            if isAtOrAfter(middle) { high = middle } else { low = middle + 1 }
        }
        return low
    }

    /// The record for `word`: the one whose display form matches ignoring case, else the most frequent.
    func recordIndex(of word: String) -> Int? {
        let key = Array(Folding.fold(word, locale: Self.locale).utf8)
        let matches = lowerBound(key, prefixOnly: false) ..< upperBound(key, prefixOnly: false)
        guard !matches.isEmpty else { return nil }
        let lowered = word.lowercased()
        return matches.first { scoredWord(at: $0).word.lowercased() == lowered }
            ?? matches.max { frequencyByte(at: $0) < frequencyByte(at: $1) }
    }
}
