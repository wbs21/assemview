import Foundation

enum ZipWriter {
    struct Entry {
        let name: String
        let data: Data
    }

    static func create(entries: [Entry], date: Date = .now) -> Data? {
        guard !entries.isEmpty, entries.count <= Int(UInt16.max) else { return nil }

        let table = crcTable
        let (dosTime, dosDate) = dosDateTime(date)
        var local = Data()
        var central = Data()

        for entry in entries {
            guard let nameData = entry.name.data(using: .utf8),
                  nameData.count <= Int(UInt16.max) else { return nil }
            let checksum = crc32(entry.data, table: table)
            let size = UInt32(entry.data.count)
            let offset = UInt32(local.count)

            local.appendUInt32(0x04034b50)
            local.appendUInt16(20)
            local.appendUInt16(0x0800)
            local.appendUInt16(0)
            local.appendUInt16(dosTime)
            local.appendUInt16(dosDate)
            local.appendUInt32(checksum)
            local.appendUInt32(size)
            local.appendUInt32(size)
            local.appendUInt16(UInt16(nameData.count))
            local.appendUInt16(0)
            local.append(nameData)
            local.append(entry.data)

            central.appendUInt32(0x02014b50)
            central.appendUInt16(20)
            central.appendUInt16(20)
            central.appendUInt16(0x0800)
            central.appendUInt16(0)
            central.appendUInt16(dosTime)
            central.appendUInt16(dosDate)
            central.appendUInt32(checksum)
            central.appendUInt32(size)
            central.appendUInt32(size)
            central.appendUInt16(UInt16(nameData.count))
            central.appendUInt16(0)
            central.appendUInt16(0)
            central.appendUInt16(0)
            central.appendUInt16(0)
            central.appendUInt32(0)
            central.appendUInt32(offset)
            central.append(nameData)
        }

        var output = local
        output.append(central)
        output.appendUInt32(0x06054b50)
        output.appendUInt16(0)
        output.appendUInt16(0)
        output.appendUInt16(UInt16(entries.count))
        output.appendUInt16(UInt16(entries.count))
        output.appendUInt32(UInt32(central.count))
        output.appendUInt32(UInt32(local.count))
        output.appendUInt16(0)
        return output
    }

    private static let crcTable: [UInt32] = (0..<256).map { value in
        var crc = UInt32(value)
        for _ in 0..<8 {
            crc = (crc & 1) != 0 ? (crc >> 1) ^ 0xEDB88320 : crc >> 1
        }
        return crc
    }

    private static func crc32(_ data: Data, table: [UInt32]) -> UInt32 {
        var crc: UInt32 = 0xFFFFFFFF
        for byte in data {
            crc = table[Int((crc ^ UInt32(byte)) & 0xFF)] ^ (crc >> 8)
        }
        return crc ^ 0xFFFFFFFF
    }

    private static func dosDateTime(_ date: Date) -> (UInt16, UInt16) {
        let components = Calendar(identifier: .gregorian).dateComponents(
            [.year, .month, .day, .hour, .minute, .second],
            from: date
        )
        let year = UInt16(max(1980, min(2107, components.year ?? 1980)) - 1980)
        let month = UInt16(max(1, min(12, components.month ?? 1)))
        let day = UInt16(max(1, min(31, components.day ?? 1)))
        let hour = UInt16(max(0, min(23, components.hour ?? 0)))
        let minute = UInt16(max(0, min(59, components.minute ?? 0)))
        let second = UInt16(max(0, min(59, components.second ?? 0)) / 2)
        let time = (hour << 11) | (minute << 5) | second
        let dateValue = (year << 9) | (month << 5) | day
        return (time, dateValue)
    }
}

private extension Data {
    mutating func appendUInt16(_ value: UInt16) {
        var little = value.littleEndian
        Swift.withUnsafeBytes(of: &little) { append(contentsOf: $0) }
    }

    mutating func appendUInt32(_ value: UInt32) {
        var little = value.littleEndian
        Swift.withUnsafeBytes(of: &little) { append(contentsOf: $0) }
    }
}
