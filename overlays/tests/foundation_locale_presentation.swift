// Copyright (C) 2026 Darling Developers
//
// Tests Locale.measurementSystem and PresentationIntent._bridgeToObjectiveC() in the Foundation Swift overlay.
// Runs on macOS and Darling.

import Darwin
import Foundation

setbuf(stdout, nil)

func parentOf(_ intent: NSPresentationIntent) -> NSPresentationIntent? {
    intent.value(forKey: "parentIntent") as? NSPresentationIntent
}

func runTests() -> Int {
    var failures = 0
    func check(_ condition: Bool, _ what: String) {
        print(condition ? "PASS" : "FAIL", what)
        if !condition { failures += 1 }
    }

    let symbols = [
        "$s10Foundation6LocaleV17measurementSystemAC011MeasurementD0Vvg",
        "$s10Foundation18PresentationIntentV19_bridgeToObjectiveCSo014NSPresentationC0CyF",
    ]
    for sym in symbols {
        check(dlsym(UnsafeMutableRawPointer(bitPattern: -2), sym) != nil, "export \(sym)")
    }

    // 1. Locale.measurementSystem
    check(Locale(identifier: "en_US").measurementSystem == .us, "en_US measurementSystem is .us")
    check(Locale(identifier: "en_GB").measurementSystem == .uk, "en_GB measurementSystem is .uk")
    check(Locale(identifier: "fr_FR").measurementSystem == .metric, "fr_FR measurementSystem is .metric")
    check(Locale(identifier: "de_DE").measurementSystem == .metric, "de_DE measurementSystem is .metric")
    check(Locale(identifier: "en_US@measure=metric").measurementSystem == .metric, "en_US@measure=metric overrides to .metric")
    check(Locale(identifier: "fr_FR@measure=ussystem").measurementSystem == .us, "fr_FR@measure=ussystem overrides to .us")
    check(Locale(identifier: "en_US@measure=uksystem").measurementSystem == .uk, "en_US@measure=uksystem overrides to .uk")
    check(Locale(identifier: "en_US@measure=imperial").measurementSystem == .uk, "en_US@measure=imperial maps legacy alias to .uk")
    check(Locale(identifier: "en_US@measure=IMPERIAL").measurementSystem == .uk, "en_US@measure=IMPERIAL maps case-insensitively to .uk")
    check(Locale(identifier: "en_US@measure=METRIC").measurementSystem == .metric, "en_US@measure=METRIC normalizes case to .metric")
    check(Locale(identifier: "en_US@ms=metric").measurementSystem == .us, "en_US@ms=metric ignores non-ICU key and keeps .us")
    check(Locale(identifier: "en-US-u-ms-metric").measurementSystem == .metric, "BCP-47 en-US-u-ms-metric overrides to .metric")
    check(Locale(identifier: "fr-FR-u-ms-ussystem").measurementSystem == .us, "BCP-47 fr-FR-u-ms-ussystem overrides to .us")
    check(Locale(identifier: "en-US-u-rg-gbzzzz").measurementSystem == .uk, "BCP-47 en-US-u-rg-gbzzzz region override yields .uk")
    check(Locale(identifier: "root").measurementSystem == .metric, "root locale falls back to .metric")
    check(!Locale(identifier: "").measurementSystem.identifier.isEmpty, "empty locale measurementSystem has non-empty identifier")
    check(!Locale.autoupdatingCurrent.measurementSystem.identifier.isEmpty, "autoupdatingCurrent measurementSystem has non-empty identifier")

    // 2. PresentationIntent <-> NSPresentationIntent bridging (all 12 kinds + nested hierarchy)
    let para = PresentationIntent(.paragraph, identity: 1)
    let nsPara = para._bridgeToObjectiveC()
    check(nsPara.intentKind == .paragraph && nsPara.identity == 1 && parentOf(nsPara) == nil, "paragraph bridges to NSPresentationIntent")
    check((nsPara as PresentationIntent) == para, "paragraph round-trips from NSPresentationIntent")
    check(AnyHashable(para) == AnyHashable(nsPara), "AnyHashable unifies PresentationIntent and NSPresentationIntent")

    let header = PresentationIntent(.header(level: 2), identity: 2)
    let nsHeader = header._bridgeToObjectiveC()
    check(nsHeader.intentKind == .header && nsHeader.headerLevel == 2 && nsHeader.identity == 2, "header bridges with level")
    check((nsHeader as PresentationIntent) == header, "header round-trips")

    let code = PresentationIntent(.codeBlock(languageHint: "swift"), identity: 3)
    let nsCode = code._bridgeToObjectiveC()
    check(nsCode.intentKind == .codeBlock && nsCode.languageHint == "swift", "codeBlock bridges with languageHint")
    check((nsCode as PresentationIntent) == code, "codeBlock round-trips")

    let codeNoLang = PresentationIntent(.codeBlock(languageHint: nil), identity: 4)
    check((codeNoLang._bridgeToObjectiveC() as PresentationIntent) == codeNoLang, "codeBlock(nil) round-trips")

    let quote = PresentationIntent(.blockQuote, identity: 5)
    let list = PresentationIntent(.orderedList, identity: 6, parent: quote)
    let item = PresentationIntent(.listItem(ordinal: 3), identity: 7, parent: list)
    let nestedPara = PresentationIntent(.paragraph, identity: 8, parent: item)
    let nsNested = nestedPara._bridgeToObjectiveC()
    check(nsNested.intentKind == .paragraph && nsNested.identity == 8, "nested innermost is paragraph")
    let p1 = parentOf(nsNested)
    let p2 = p1.flatMap(parentOf)
    let p3 = p2.flatMap(parentOf)
    check(p1?.intentKind == .listItem && p1?.ordinal == 3, "nested parent is listItem(3)")
    check(p2?.intentKind == .orderedList, "nested grandparent is orderedList")
    check(p3?.intentKind == .blockQuote, "nested root is blockQuote")
    check(p3.flatMap(parentOf) == nil, "nested root has nil parent")
    check((nsNested as PresentationIntent) == nestedPara, "4-level nested hierarchy round-trips")

    let ulist = PresentationIntent(.unorderedList, identity: 9)
    check((ulist._bridgeToObjectiveC() as PresentationIntent) == ulist, "unorderedList round-trips")

    let brk = PresentationIntent(.thematicBreak, identity: 10)
    check((brk._bridgeToObjectiveC() as PresentationIntent) == brk, "thematicBreak round-trips")

    let cols: [PresentationIntent.TableColumn] = [.init(alignment: .left), .init(alignment: .center), .init(alignment: .right)]
    let table = PresentationIntent(.table(columns: cols), identity: 11)
    let headerRow = PresentationIntent(.tableHeaderRow, identity: 12, parent: table)
    let row = PresentationIntent(.tableRow(rowIndex: 1), identity: 13, parent: table)
    let cell = PresentationIntent(.tableCell(columnIndex: 2), identity: 14, parent: row)
    let nsCell = cell._bridgeToObjectiveC()
    let nsRow = parentOf(nsCell)
    let nsTable = nsRow.flatMap(parentOf)
    check(nsCell.intentKind == .tableCell && nsCell.column == 2, "tableCell bridges column")
    check(nsRow?.intentKind == .tableRow && nsRow?.row == 1, "tableRow bridges row")
    check(nsTable?.intentKind == .table && nsTable?.columnCount == 3, "table bridges columnCount")
    check((nsCell as PresentationIntent) == cell, "table cell hierarchy round-trips")
    check((headerRow._bridgeToObjectiveC() as PresentationIntent) == headerRow, "tableHeaderRow round-trips")

    // 3. Conditional bridging failure case
    let badAlignTable = NSPresentationIntent.tableIntent(withIdentity: 15, columnCount: 1, alignments: [NSNumber(value: 99)], nestedInside: nil)
    check((badAlignTable as Any as? PresentationIntent) == nil, "invalid table alignment fails conditional bridge")
    var failedBridge: PresentationIntent? = para
    check(!PresentationIntent._conditionallyBridgeFromObjectiveC(badAlignTable, result: &failedBridge) && failedBridge == nil, "failed conditional bridge clears result")

    // 4. AttributedString <-> NSAttributedString bridging with presentationIntent
    var attr = AttributedString("Hello")
    attr.presentationIntent = nestedPara
    let nsAttr = NSAttributedString(attr)
    let rawAttrVal = nsAttr.attribute(.presentationIntent, at: 0, effectiveRange: nil)
    check(rawAttrVal is NSPresentationIntent, "NSAttributedString stores bridged NSPresentationIntent")
    let roundTripped = try? AttributedString(nsAttr, including: \.foundation)
    check(roundTripped?.presentationIntent == nestedPara, "AttributedString <-> NSAttributedString preserves presentationIntent")

    return failures
}

let failures = runTests()
print(failures == 0 ? "PASS all" : "FAIL \(failures)")
exit(failures == 0 ? 0 : 1)
