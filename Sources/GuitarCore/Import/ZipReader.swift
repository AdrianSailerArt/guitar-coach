import Compression
import Foundation

/// Liest einzelne Dateien aus einem ZIP. Guitar Pro 7/8 und gepacktes MusicXML sind ZIP-Archive.
struct ZipReader {
    private struct Entry { let method: Int, packed: Int, size: Int, offset: Int }

    private static let sizeLimit = 64 * 1_024 * 1_024
    private let bytes: [UInt8]
    private var entries: [String: Entry] = [:]

    var names: [String] { entries.keys.sorted() }

    init?(_ data: Data) {
        bytes = [UInt8](data)
        // Das Verzeichnis steht am Ende, davor höchstens ein 64-KB-Kommentar.
        guard bytes.count >= 22, let end = (max(0, bytes.count - 65_557)...(bytes.count - 22)).last(where: { number($0, 4) == 0x0605_4B50 }),
              let count = number(end + 10, 2), var position = number(end + 16, 4) else { return nil }
        for _ in 0..<count {
            guard number(position, 4) == 0x0201_4B50, let method = number(position + 10, 2), let packed = number(position + 20, 4),
                  let size = number(position + 24, 4), let nameLength = number(position + 28, 2), let extra = number(position + 30, 2),
                  let comment = number(position + 32, 2), let offset = number(position + 42, 4),
                  position + 46 + nameLength <= bytes.count else { return nil }
            let name = String(decoding: bytes[(position + 46)..<(position + 46 + nameLength)], as: UTF8.self)
            entries[name] = Entry(method: method, packed: packed, size: size, offset: offset)
            position += 46 + nameLength + extra + comment
        }
    }

    func file(_ name: String) -> Data? {
        guard let entry = entries[name], entry.size <= Self.sizeLimit, number(entry.offset, 4) == 0x0403_4B50,
              let nameLength = number(entry.offset + 26, 2), let extra = number(entry.offset + 28, 2) else { return nil }
        let start = entry.offset + 30 + nameLength + extra
        guard start + entry.packed <= bytes.count else { return nil }
        let content = Array(bytes[start..<(start + entry.packed)])
        switch entry.method {
        case 0: return Data(content)
        case 8:
            guard entry.size > 0 else { return Data() }
            var output = [UInt8](repeating: 0, count: entry.size)
            let written = compression_decode_buffer(&output, entry.size, content, content.count, nil, COMPRESSION_ZLIB)
            return written == entry.size ? Data(output) : nil
        default: return nil
        }
    }

    private func number(_ offset: Int, _ length: Int) -> Int? {
        guard offset >= 0, offset + length <= bytes.count else { return nil }
        return (0..<length).reduce(0) { $0 | Int(bytes[offset + $1]) << (8 * $1) }
    }
}
