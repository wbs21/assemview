import Foundation

struct BOMRow: Equatable {
    let name: String
    let quantity: Int
    let parent: String
}

enum BOMBuilder {
    static func rows(from roots: [AssemblyNode]) -> [BOMRow] {
        struct Group {
            var quantity = 0
            var name = ""
            var parent = ""
        }
        var grouped: [String: Group] = [:]

        func walk(_ node: AssemblyNode, parentName: String) {
            if node.isPart {
                let name = node.name.trimmingCharacters(in: .whitespacesAndNewlines)
                let displayName = name.isEmpty ? node.id : name
                let parent = parentName.isEmpty ? "—" : parentName
                let key = displayName + "|" + parent
                var group = grouped[key] ?? Group(name: displayName, parent: parent)
                group.quantity += 1
                grouped[key] = group
            } else {
                for child in node.children ?? [] {
                    walk(child, parentName: node.name)
                }
            }
        }

        for root in roots {
            walk(root, parentName: "")
        }

        return grouped.values.map { value in
            BOMRow(name: value.name, quantity: value.quantity, parent: value.parent)
        }
        .sorted {
            let nameOrder = $0.name.localizedCaseInsensitiveCompare($1.name)
            if nameOrder == .orderedSame {
                return $0.parent.localizedCaseInsensitiveCompare($1.parent) == .orderedAscending
            }
            return nameOrder == .orderedAscending
        }
    }

    static func counts(from roots: [AssemblyNode]) -> (parts: Int, assemblies: Int) {
        var parts = 0
        var assemblies = 0
        func walk(_ node: AssemblyNode) {
            if node.isPart {
                parts += 1
            } else {
                assemblies += 1
                for child in node.children ?? [] {
                    walk(child)
                }
            }
        }
        for root in roots {
            walk(root)
        }
        return (parts, assemblies)
    }
}
