// The table row content, table initializers and dialog modifiers of SwiftUI, used the way an application writes them.
// Run in a guest: the program prints one line per check and exits with 1 when one fails.

import Foundation
import SwiftUI

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok: \(label)" : "FAIL: \(label)")
    if !condition { failures += 1 }
}

struct Item: Identifiable {
    let id: Int
    var name: String { "item \(id)" }
}

@MainActor
func rowCount<R: TableRowContent>(@TableRowBuilder<Item> _ rows: () -> R) -> Int where R.TableRowValue == Item {
    rows()._tableRows().count
}

@MainActor
func run() {
    let flag = Bool(truncating: 1)
    check(rowCount { if flag { TableRow(Item(id: 1)) } } == 1, "rows: if, taken")
    check(rowCount { if !flag { TableRow(Item(id: 1)) } } == 0, "rows: if, not taken")
    check(rowCount { if flag { TableRow(Item(id: 1)); TableRow(Item(id: 2)) } else { TableRow(Item(id: 3)) } } == 2, "rows: if/else")
    check(rowCount { DisclosureTableRow(Item(id: 1)) { TableRow(Item(id: 2)) } } == 1, "rows: children are not rows until expanded")
    check(rowCount { Section("title") { TableRow(Item(id: 1)); TableRow(Item(id: 2)) } } == 3, "rows: a titled section adds a header row")

    var selection: Int? = nil
    var order = [KeyPathComparator(\Item.name)]
    var suppressed = false
    let single = Binding(get: { selection }, set: { selection = $0 })
    let table = Table(selection: single) {
        TableColumn("Name") { (item: Item) in Text(item.name) }
    } rows: {
        TableRow(Item(id: 1))
    }
    let sorted = Table(selection: single, sortOrder: Binding(get: { order }, set: { order = $0 })) {
        TableColumn("Name", value: \Item.name)
    } rows: {
        TableRow(Item(id: 1))
    }
    let view = Text("x")
        .alert("title", isPresented: .constant(false), presenting: Item(id: 1)) { item in Button(item.name) {} }
        .dialogSuppressionToggle("Do not ask again", isSuppressed: Binding(get: { suppressed }, set: { suppressed = $0 }))
        .selectionDisabled()
        .foregroundStyle(.link)
    check("\(type(of: table))".hasPrefix("Table<") && "\(type(of: sorted))".hasPrefix("Table<"), "tables with an optional selection")
    check("\(type(of: view))".count > 0, "alert, dialog suppression, selection and link style modifiers")
}

MainActor.assumeIsolated { run() }
if failures != 0 { exit(1) }
