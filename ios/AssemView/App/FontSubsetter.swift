import Foundation

/// Best-effort TrueType subsetter used when exporting report templates.
/// Returns nil for CFF/OTTO fonts or malformed data so callers can embed the full font.
enum FontSubsetter {
    private struct Table {
        let tag: String
        let offset: Int
        let length: Int
    }

    static func subset(data: Data, characters: Set<Unicode.Scalar>) -> Data? {
        guard data.count >= 12,
              data.u16(0) == 0x0001, data.u16(2) == 0x0000 else { return nil }
        let tableCount = Int(data.u16(4))
        guard tableCount > 0, data.count >= 12 + tableCount * 16 else { return nil }

        var tables: [String: Table] = [:]
        for index in 0..<tableCount {
            let base = 12 + index * 16
            let tag = String(data: data[base..<base + 4], encoding: .ascii) ?? ""
            let offset = Int(data.u32(base + 8))
            let length = Int(data.u32(base + 12))
            guard offset >= 0, length >= 0, offset + length <= data.count else { return nil }
            tables[tag] = Table(tag: tag, offset: offset, length: length)
        }
        let required = ["head", "hhea", "maxp", "hmtx", "loca", "glyf", "cmap", "name", "OS/2"]
        for tag in required where tables[tag] == nil { return nil }

        guard let head = tables["head"], let hhea = tables["hhea"],
              let maxp = tables["maxp"], let hmtx = tables["hmtx"],
              let loca = tables["loca"], let glyf = tables["glyf"],
              let cmap = tables["cmap"], let name = tables["name"],
              let os2 = tables["OS/2"] else { return nil }

        let numGlyphs = Int(data.u16(maxp.offset + 4))
        guard numGlyphs > 0 else { return nil }
        let indexToLocFormat = data.i16(head.offset + 50)
        guard indexToLocFormat == 0 || indexToLocFormat == 1 else { return nil }

        func locaOffset(_ glyph: Int) -> Int {
            if indexToLocFormat == 0 {
                return Int(data.u16(loca.offset + glyph * 2)) * 2
            }
            return Int(data.u32(loca.offset + glyph * 4))
        }

        var glyphMap: [UInt32: UInt16] = [:]
        if let format12 = findFormat12(cmap: cmap, data: data) {
            let nGroups = Int(data.u32(format12 + 12))
            for group in 0..<nGroups {
                let base = format12 + 16 + group * 12
                let start = data.u32(base)
                let end = data.u32(base + 4)
                let startGlyph = data.u32(base + 8)
                for scalar in characters where scalar.value >= start && scalar.value <= end {
                    let glyph = startGlyph + (scalar.value - start)
                    if glyph < UInt32(numGlyphs) { glyphMap[scalar.value] = UInt16(glyph) }
                }
            }
        } else if let format4 = findFormat4(cmap: cmap, data: data) {
            for scalar in characters {
                if let glyph = glyphFormat4(format4, character: UInt16(truncatingIfNeeded: scalar.value), data: data) {
                    glyphMap[scalar.value] = glyph
                }
            }
        }
        guard !glyphMap.isEmpty else { return nil }

        var usedGlyphs = Set<UInt16>(glyphMap.values)
        usedGlyphs.insert(0)
        var cursor = 0
        var glyphList = Array(usedGlyphs).filter { $0 < UInt16(numGlyphs) }.sorted()
        while cursor < glyphList.count {
            let glyph = Int(glyphList[cursor])
            cursor += 1
            let start = locaOffset(glyph)
            let end = locaOffset(min(glyph + 1, numGlyphs))
            guard start >= 0, end <= glyf.length, start <= end else { continue }
            let glyphData = data[glyf.offset + start..<glyf.offset + end]
            if glyphData.count >= 10, Int16(bitPattern: glyphData.u16(0)) < 0 {
                var offset = 10
                while offset + 4 <= glyphData.count {
                    let flags = glyphData.u16(offset)
                    let component = glyphData.u16(offset + 2)
                    if !usedGlyphs.contains(component), component < UInt16(numGlyphs) {
                        usedGlyphs.insert(component)
                        glyphList.append(component)
                    }
                    offset += 4
                    if flags & 0x0008 != 0 { offset += 2 }
                    if flags & 0x0040 != 0 { offset += 4 }
                    if flags & 0x0080 != 0 { offset += 8 }
                    if flags & 0x0020 == 0 { break }
                }
            }
        }
        glyphList = Array(usedGlyphs).filter { $0 < UInt16(numGlyphs) }.sorted()
        var remap: [UInt16: UInt16] = [:]
        for (newIndex, old) in glyphList.enumerated() {
            remap[old] = UInt16(newIndex)
        }

        var newGlyf = Data()
        var newLocaOffsets: [Int] = []
        for old in glyphList {
            newLocaOffsets.append(newGlyf.count)
            let start = locaOffset(Int(old))
            let end = locaOffset(min(Int(old) + 1, numGlyphs))
            guard start >= 0, end <= glyf.length, start <= end else { return nil }
            var glyphBytes = Data(data[glyf.offset + start..<glyf.offset + end])
            if glyphBytes.count >= 10, Int16(bitPattern: glyphBytes.u16(0)) < 0 {
                var offset = 10
                while offset + 4 <= glyphBytes.count {
                    let flags = glyphBytes.u16(offset)
                    let component = glyphBytes.u16(offset + 2)
                    if let mapped = remap[component] {
                        glyphBytes.writeU16(mapped, at: offset + 2)
                    }
                    offset += 4
                    if flags & 0x0008 != 0 { offset += 2 }
                    if flags & 0x0040 != 0 { offset += 4 }
                    if flags & 0x0080 != 0 { offset += 8 }
                    if flags & 0x0020 == 0 { break }
                }
            }
            newGlyf.append(glyphBytes)
            while newGlyf.count % 4 != 0 { newGlyf.append(0) }
        }
        newLocaOffsets.append(newGlyf.count)
        let useShortLoca = (newLocaOffsets.max() ?? 0) <= 0x20000
        var newLoca = Data()
        for offset in newLocaOffsets {
            if useShortLoca {
                newLoca.appendU16(UInt16(offset / 2))
            } else {
                newLoca.appendU32(UInt32(offset))
            }
        }

        let numberOfHMetrics = Int(data.u16(hhea.offset + 34))
        guard numberOfHMetrics > 0 else { return nil }
        let lastAdvance = data.u16(hmtx.offset + (numberOfHMetrics - 1) * 4)
        var newHmtx = Data()
        for old in glyphList {
            let oldIndex = Int(old)
            let advance: UInt16
            let lsb: Int16
            if oldIndex < numberOfHMetrics {
                advance = data.u16(hmtx.offset + oldIndex * 4)
                lsb = data.i16(hmtx.offset + oldIndex * 4 + 2)
            } else {
                advance = lastAdvance
                lsb = data.i16(hmtx.offset + numberOfHMetrics * 4 + (oldIndex - numberOfHMetrics) * 2)
            }
            newHmtx.appendU16(advance)
            newHmtx.appendU16(UInt16(bitPattern: lsb))
        }

        var newCmapGroups: [(UInt32, UInt32, UInt32)] = []
        for scalar in characters.sorted(by: { $0.value < $1.value }) {
            guard let glyph = glyphMap[scalar.value], let mapped = remap[glyph] else { continue }
            if let last = newCmapGroups.last, last.1 + 1 == scalar.value, last.2 + 1 == UInt32(mapped) {
                newCmapGroups[newCmapGroups.count - 1].1 = scalar.value
                newCmapGroups[newCmapGroups.count - 1].2 = last.2
                newCmapGroups[newCmapGroups.count - 1] = (last.0, scalar.value, last.2)
            } else {
                newCmapGroups.append((scalar.value, scalar.value, UInt32(mapped)))
            }
        }
        guard !newCmapGroups.isEmpty else { return nil }
        let subtableLength = 16 + newCmapGroups.count * 12
        var newCmap = Data()
        newCmap.appendU16(0)
        newCmap.appendU16(1)
        newCmap.appendU16(3)
        newCmap.appendU16(10)
        newCmap.appendU32(12)
        newCmap.appendU16(12)
        newCmap.appendU16(0)
        newCmap.appendU32(UInt32(subtableLength))
        newCmap.appendU32(0)
        newCmap.appendU32(UInt32(newCmapGroups.count))
        for group in newCmapGroups {
            newCmap.appendU32(group.0)
            newCmap.appendU32(group.1)
            newCmap.appendU32(group.2)
        }

        var newHead = Data(data[head.offset..<head.offset + head.length])
        newHead.writeU16(useShortLoca ? 0 : 1, at: 50)
        newHead.writeU32(0, at: 8)
        var newHhea = Data(data[hhea.offset..<hhea.offset + hhea.length])
        newHhea.writeU16(UInt16(glyphList.count), at: 34)
        var newMaxp = Data(data[maxp.offset..<maxp.offset + maxp.length])
        newMaxp.writeU16(UInt16(glyphList.count), at: 4)

        var newPost = Data()
        newPost.appendU32(0x00030000)
        newPost.appendU32(0)
        newPost.appendU16(0)
        newPost.appendU16(0)
        newPost.appendU32(0)
        newPost.appendU32(0)
        newPost.appendU32(0)
        newPost.appendU32(0)
        newPost.appendU32(0)

        let newTables: [(String, Data)] = [
            ("OS/2", Data(data[os2.offset..<os2.offset + os2.length])),
            ("cmap", newCmap),
            ("glyf", newGlyf),
            ("head", newHead),
            ("hhea", newHhea),
            ("hmtx", newHmtx),
            ("loca", newLoca),
            ("maxp", newMaxp),
            ("name", Data(data[name.offset..<name.offset + name.length])),
            ("post", newPost)
        ].sorted { $0.0 < $1.0 }

        let count = newTables.count
        let searchRange = 1 << Int(floor(log2(Double(count))))
        let entrySelector = Int(floor(log2(Double(count))))
        let rangeShift = count * 16 - searchRange * 16
        var output = Data()
        output.appendU32(0x00010000)
        output.appendU16(UInt16(count))
        output.appendU16(UInt16(searchRange * 16))
        output.appendU16(UInt16(entrySelector))
        output.appendU16(UInt16(rangeShift))
        var tableOffset = 12 + count * 16
        var records: [(String, UInt32, Int, Int)] = []
        for (tag, tableData) in newTables {
            let checksum = dataChecksum(tableData)
            records.append((tag, checksum, tableOffset, tableData.count))
            tableOffset += (tableData.count + 3) & ~3
        }
        for (tag, checksum, offset, length) in records {
            if let tagData = tag.data(using: .ascii), tagData.count == 4 {
                output.append(tagData)
            } else {
                output.append(contentsOf: [0, 0, 0, 0])
            }
            output.appendU32(checksum)
            output.appendU32(UInt32(offset))
            output.appendU32(UInt32(length))
        }
        let headOffset = records.first(where: { $0.0 == "head" })?.2 ?? 0
        for (_, tableData) in newTables {
            output.append(tableData)
            while output.count % 4 != 0 { output.append(0) }
        }
        let total = dataChecksum(output)
        let adjustment = UInt32(0xB1B0AFBA) &- total
        output.writeU32(adjustment, at: headOffset + 8)
        return output
    }

    private static func findFormat12(cmap: Table, data: Data) -> Int? {
        let count = Int(data.u16(cmap.offset + 2))
        for index in 0..<count {
            let base = cmap.offset + 4 + index * 8
            let platform = data.u16(base)
            let encoding = data.u16(base + 2)
            let offset = Int(data.u32(base + 4))
            let sub = cmap.offset + offset
            guard sub + 2 <= data.count, data.u16(sub) == 12 else { continue }
            if (platform == 3 && encoding == 10) || (platform == 0 && encoding == 4) {
                return sub
            }
        }
        return nil
    }

    private static func findFormat4(cmap: Table, data: Data) -> Int? {
        let count = Int(data.u16(cmap.offset + 2))
        for index in 0..<count {
            let base = cmap.offset + 4 + index * 8
            let platform = data.u16(base)
            let encoding = data.u16(base + 2)
            let offset = Int(data.u32(base + 4))
            let sub = cmap.offset + offset
            guard sub + 2 <= data.count, data.u16(sub) == 4 else { continue }
            if (platform == 3 && encoding == 1) || (platform == 0 && encoding == 3) {
                return sub
            }
        }
        return nil
    }

    private static func glyphFormat4(_ sub: Int, character: UInt16, data: Data) -> UInt16? {
        let segCount = Int(data.u16(sub + 6)) / 2
        guard segCount > 0 else { return nil }
        let endCodes = sub + 14
        let startCodes = endCodes + segCount * 2 + 2
        let deltas = startCodes + segCount * 2
        let rangeOffsets = deltas + segCount * 2
        for index in 0..<segCount {
            let end = data.u16(endCodes + index * 2)
            let start = data.u16(startCodes + index * 2)
            guard character >= start, character <= end else { continue }
            let delta = data.u16(deltas + index * 2)
            let rangeOffset = data.u16(rangeOffsets + index * 2)
            if rangeOffset == 0 {
                return UInt16(truncatingIfNeeded: UInt32(character) + UInt32(delta))
            }
            let address = rangeOffsets + index * 2 + Int(rangeOffset) + Int(character - start) * 2
            guard address + 2 <= data.count else { return nil }
            let glyph = data.u16(address)
            if glyph == 0 { return nil }
            return UInt16(truncatingIfNeeded: UInt32(glyph) + UInt32(delta))
        }
        return nil
    }

    private static func dataChecksum(_ data: Data) -> UInt32 {
        var sum: UInt32 = 0
        var index = 0
        while index < data.count {
            var word: UInt32 = 0
            for offset in 0..<4 {
                word <<= 8
                if index + offset < data.count {
                    word |= UInt32(data[index + offset])
                }
            }
            sum = sum &+ word
            index += 4
        }
        return sum
    }
}

private extension Data {
    func u16(_ offset: Int) -> UInt16 {
        guard offset + 2 <= count else { return 0 }
        return withUnsafeBytes { $0.loadUnaligned(fromByteOffset: offset, as: UInt16.self).bigEndian }
    }

    func i16(_ offset: Int) -> Int16 {
        Int16(bitPattern: u16(offset))
    }

    func u32(_ offset: Int) -> UInt32 {
        guard offset + 4 <= count else { return 0 }
        return withUnsafeBytes { $0.loadUnaligned(fromByteOffset: offset, as: UInt32.self).bigEndian }
    }

    mutating func appendU16(_ value: UInt16) {
        append(UInt8((value >> 8) & 0xFF))
        append(UInt8(value & 0xFF))
    }

    mutating func appendU32(_ value: UInt32) {
        append(UInt8((value >> 24) & 0xFF))
        append(UInt8((value >> 16) & 0xFF))
        append(UInt8((value >> 8) & 0xFF))
        append(UInt8(value & 0xFF))
    }

    mutating func writeU16(_ value: UInt16, at offset: Int) {
        guard offset + 2 <= count else { return }
        self[offset] = UInt8((value >> 8) & 0xFF)
        self[offset + 1] = UInt8(value & 0xFF)
    }

    mutating func writeU32(_ value: UInt32, at offset: Int) {
        guard offset + 4 <= count else { return }
        self[offset] = UInt8((value >> 24) & 0xFF)
        self[offset + 1] = UInt8((value >> 16) & 0xFF)
        self[offset + 2] = UInt8((value >> 8) & 0xFF)
        self[offset + 3] = UInt8(value & 0xFF)
    }
}
