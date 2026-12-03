#!/usr/bin/env python3
"""Build the binary word lists the keyboard reads memory-mapped (format v1).

Sources (Leipzig Corpora Collection, https://wortschatz-leipzig.de, CC BY 4.0,
1M-sentence collections downloaded from https://downloads.wortschatz-leipzig.de/corpora/):
  cs: ces_news_2023_1M, ces_web_2012_1M
      (no newer Czech web collection exists on the server)
  en: eng_news_2023_1M, eng-com_web-public_2018_1M

Rerun (corpora are git-ignored; extract each .tar.gz into scripts/corpora/<name>/; the CS/EN news and EN web archives hold a nested <name>/ folder):
  python3 scripts/build-wordlist.py --lang cs \
      --out swipey-keyboard/Resources/WordLists/wordlist-cs.bin \
      scripts/corpora/ces_news_2023_1M/*/*-sentences.txt \
      scripts/corpora/ces_web_2012_1M/*-sentences.txt
  python3 scripts/build-wordlist.py --lang en \
      --out swipey-keyboard/Resources/WordLists/wordlist-en.bin \
      scripts/corpora/eng_news_2023_1M/*/*-sentences.txt \
      scripts/corpora/eng-com_web-public_2018_1M/*/*-sentences.txt

Debug a built file:
  python3 scripts/build-wordlist.py --query dek swipey-keyboard/Resources/WordLists/wordlist-cs.bin
  python3 scripts/build-wordlist.py --followers dobrý swipey-keyboard/Resources/WordLists/wordlist-cs.bin

Binary format v1 (little-endian):
  Header, 32 bytes: "SWWL", u32 version=1, u32 wordCount, u32 recordsOffset,
    u32 stringsOffset, u32 followersOffset, u32 sentenceStartFollowersStart,
    u32 sentenceStartFollowersCount
  Record, 16 bytes (sorted by folded UTF-8 bytes): u32 foldedOffset, u32 displayOffset,
    u8 foldedLength, u8 displayLength, u8 frequency, u8 followerCount, u32 followersStart
  Follower entry, u32: (wordIndex << 8) | pairScore

Folding (matches Swift's folding(.caseInsensitive, .diacriticInsensitive)):
  replace U+2019 with ', NFD, drop Mn marks, lowercase, NFC.
"""

import argparse
import math
import re
import struct
import sys
import unicodedata
from collections import Counter, defaultdict

MAGIC = b"SWWL"
VERSION = 1
MAX_BYTES = 8 * 1024 * 1024
TOKEN = re.compile(r"[^\W_]+(?:['’-][^\W_]+)*")
DIGIT = re.compile(r"\d")
DEFAULT_WORDS = {"cs": 150_000, "en": 80_000}
START_FOLLOWERS = 32
MAX_WORD_BYTES = 100


def fold(text):
    text = text.replace("’", "'")
    decomposed = unicodedata.normalize("NFD", text)
    stripped = "".join(c for c in decomposed if unicodedata.category(c) != "Mn")
    return unicodedata.normalize("NFC", stripped.lower())


def tokens(line):
    line = unicodedata.normalize("NFC", line).replace("’", "'")
    return [t for t in TOKEN.findall(line) if not DIGIT.search(t) and len(t.encode()) <= MAX_WORD_BYTES]


def sentences(paths):
    for path in paths:
        with open(path, encoding="utf-8", errors="replace") as handle:
            for line in handle:
                _, _, text = line.partition("\t")
                yield tokens(text or line)


def clamp(value, low, high):
    return max(low, min(high, value))


def count_surfaces(paths):
    """surface -> [total, midSentence]"""
    stats = defaultdict(lambda: [0, 0])
    starts = 0
    for words in sentences(paths):
        if not words:
            continue
        starts += 1
        for position, word in enumerate(words):
            entry = stats[word]
            entry[0] += 1
            if position > 0:
                entry[1] += 1
    return stats, starts


def group_words(stats):
    """Merge surfaces that differ only in case. Returns lowercase key -> (count, display).
    Words that differ in diacritics (`ze`/`že`) stay separate records."""
    groups = defaultdict(list)
    for surface, (total, mid) in stats.items():
        groups[surface.lower()].append((surface, total, mid))
    words = {}
    for key, surfaces in groups.items():
        total = sum(s[1] for s in surfaces)
        mid_total = sum(s[2] for s in surfaces)
        mid_capital = sum(s[2] for s in surfaces if s[0][0].isupper())
        if mid_total > 0 and mid_capital / mid_total >= 0.8:
            capitals = [s for s in surfaces if s[0][0].isupper()]
            display = max(capitals, key=lambda s: (s[2], s[1]))[0]
        else:
            lowered = Counter()
            for surface, count, _ in surfaces:
                lowered[surface.lower()] += count
            display = lowered.most_common(1)[0][0]
        if len(display.encode()) > 255 or len(fold(key).encode()) > 255:
            continue
        words[key] = (total, display)
    return words


def count_pairs(paths, rank_of, start_id):
    """(prev << 24 | next) -> count, ids are ranks by count; start_id marks sentence start."""
    pairs = Counter()
    for words in sentences(paths):
        previous = start_id
        for word in words:
            current = rank_of.get(word.lower())
            if current is None:
                previous = None
                continue
            if previous is not None:
                pairs[(previous << 24) | current] += 1
            previous = current
    return pairs


def frequency_byte(count):
    return clamp(round(8 * math.log(count)), 0, 255)


def pair_score(pair_count, previous_count):
    return clamp(round(8 * math.log(1000 * pair_count / previous_count)), 1, 255)


def serialize(ranked, pairs, start_count, word_limit, follower_limit, min_pair):
    """ranked: list of (lowercase key, display, count) by count desc. Returns bytes.
    Records are sorted by folded bytes, then display bytes, so equal folded forms stay deterministic."""
    kept = ranked[:word_limit]
    order = sorted(range(len(kept)), key=lambda r: (fold(kept[r][0]).encode(), kept[r][1].encode()))
    index_of_rank = {rank: index for index, rank in enumerate(order)}
    start_id = len(ranked)  # sentinel used when counting pairs

    followers_of = defaultdict(list)
    for key, count in pairs.items():
        previous, current = key >> 24, key & 0xFFFFFF
        if count < min_pair or current >= word_limit:
            continue
        if previous != start_id and previous >= word_limit:
            continue
        followers_of[previous].append((count, current))

    strings = bytearray()
    offsets = {}

    def intern(text):
        if text not in offsets:
            offsets[text] = len(strings)
            strings.extend(text.encode())
        return offsets[text]

    followers = []

    def emit(previous, previous_count, limit):
        top = sorted(followers_of.get(previous, []), key=lambda p: (-p[0], kept[p[1]][0]))[:limit]
        start = len(followers)
        entries = [(pair_score(c, previous_count), index_of_rank[w]) for c, w in top]
        entries.sort(key=lambda e: (-e[0], e[1]))
        followers.extend((index << 8) | score for score, index in entries)
        return start, len(entries)

    records = bytearray()
    for index, rank in enumerate(order):
        key, display, count = kept[rank]
        folded = fold(key)
        start, number = emit(rank, count, follower_limit)
        records += struct.pack(
            "<IIBBBBI",
            intern(folded), intern(display),
            len(folded.encode()), len(display.encode()),
            frequency_byte(count), number, start,
        )
    start_first, start_number = emit(start_id, start_count, START_FOLLOWERS)

    records_offset = 32
    strings_offset = records_offset + len(records)
    followers_offset = strings_offset + len(strings)
    followers_offset += (-followers_offset) % 4
    header = MAGIC + struct.pack(
        "<IIIIIII", VERSION, len(kept), records_offset, strings_offset,
        followers_offset, start_first, start_number,
    )
    padding = bytes(followers_offset - strings_offset - len(strings))
    body = b"".join(struct.pack("<I", f) for f in followers)
    return header + bytes(records) + bytes(strings) + padding + body


def build(args):
    stats, starts = count_surfaces(args.inputs)
    words = group_words(stats)
    ranked = sorted(((k, v[1], v[0]) for k, v in words.items()), key=lambda w: (-w[2], w[0]))
    word_limit = min(args.words or DEFAULT_WORDS[args.lang], len(ranked))
    ranked = ranked[:word_limit]
    print(f"{len(words)} distinct words, keeping {len(ranked)}", file=sys.stderr)
    rank_of = {w[0]: i for i, w in enumerate(ranked)}
    pairs = count_pairs(args.inputs, rank_of, len(ranked))
    print(f"{len(pairs)} distinct pairs", file=sys.stderr)

    follower_limit = args.followers_per_word
    min_pair = args.min_pair
    while True:
        data = serialize(ranked, pairs, starts, word_limit, follower_limit, min_pair)
        print(f"words={word_limit} followers={follower_limit} minPair={min_pair}: {len(data)} bytes", file=sys.stderr)
        if len(data) <= MAX_BYTES:
            break
        if follower_limit > 8:
            follower_limit -= 4
        elif min_pair < 8:
            min_pair += 1
        else:
            word_limit = int(word_limit * 0.9)
    with open(args.out, "wb") as handle:
        handle.write(data)
    print(f"wrote {args.out}: {len(data)} bytes, {word_limit} words", file=sys.stderr)


class WordList:
    def __init__(self, path):
        with open(path, "rb") as handle:
            self.data = handle.read()
        magic, version, count, rec, strs, fol, self.start_first, self.start_count = struct.unpack_from(
            "<4sIIIIIII", self.data)
        assert magic == MAGIC and version == VERSION, "not a v1 word list"
        self.count, self.rec, self.strs, self.fol = count, rec, strs, fol

    def record(self, index):
        fo, do, fl, dl, freq, fc, fs = struct.unpack_from("<IIBBBBI", self.data, self.rec + 16 * index)
        s = self.strs
        return (self.data[s + fo:s + fo + fl].decode(), self.data[s + do:s + do + dl].decode(), freq, fc, fs)

    def follower_entries(self, start, number):
        raw = struct.unpack_from(f"<{number}I", self.data, self.fol + 4 * start)
        return [(self.record(e >> 8)[1], e & 0xFF) for e in raw]


def debug(args):
    wordlist = WordList(args.inputs[0])
    if args.query is not None:
        prefix = fold(args.query)
        hits = []
        for index in range(wordlist.count):
            folded, display, freq, _, _ = wordlist.record(index)
            if folded.startswith(prefix):
                hits.append((freq, display))
        for freq, display in sorted(hits, key=lambda h: -h[0])[:10]:
            print(f"{display}\t{freq}")
    else:
        target = fold(args.followers)
        for index in range(wordlist.count):
            folded, display, freq, number, start = wordlist.record(index)
            if folded == target:
                print(f"{display} (frequency {freq}, {number} followers)")
                for name, score in wordlist.follower_entries(start, number):
                    print(f"  {name}\t{score}")
                return
        print("not found")


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--lang", choices=sorted(DEFAULT_WORDS))
    parser.add_argument("--out")
    parser.add_argument("--words", type=int, help="vocabulary size (default per language)")
    parser.add_argument("--followers-per-word", type=int, default=16)
    parser.add_argument("--min-pair", type=int, default=3)
    parser.add_argument("--query", help="debug: list words starting with this prefix")
    parser.add_argument("--followers", help="debug: list followers of this word")
    parser.add_argument("inputs", nargs="+", help="sentence files to build from, or the built file in debug mode")
    args = parser.parse_args()
    if args.query is not None or args.followers is not None:
        debug(args)
    elif args.lang and args.out:
        build(args)
    else:
        parser.error("build mode needs --lang and --out")


if __name__ == "__main__":
    main()
