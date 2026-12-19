// Copyright (C) 2026 Lubos Dolezel
//
// ArgumentParserInternal.framework is swift-argument-parser built under that module name: a command declares
// options, flags and arguments with the property wrappers, and parsing a command line fills them in; a missing
// required value or an unknown option is an error; the help text lists what was declared.
import ArgumentParserInternal
import Foundation

var failures = 0
func check(_ condition: Bool, _ message: String) {
    if !condition { print("FAIL: \(message)"); failures += 1 }
}

struct Greet: ParsableCommand {
    static let configuration = CommandConfiguration(commandName: "greet", abstract: "Greets.", version: "1.0")

    @Flag(name: .shortAndLong, help: "Be loud.")
    var loud = false

    @Option(name: .long, help: "How many times.")
    var count: Int = 1

    @Option(name: [.customLong("tag"), .customShort("t")], parsing: .singleValue)
    var tags: [String] = []

    @Argument(help: "Who to greet.")
    var name: String
}

do {
    let command = try Greet.parse(["--loud", "--count", "3", "-t", "a", "--tag", "b", "world"])
    check(command.loud, "the flag is set")
    check(command.count == 3, "the option value is parsed as an Int")
    check(command.tags == ["a", "b"], "a repeated option collects its values")
    check(command.name == "world", "the positional argument is read")
} catch {
    check(false, "parse failed: \(error)")
}

func fails(_ arguments: [String]) -> Bool {
    do { _ = try Greet.parse(arguments); return false } catch { return true }
}
check(fails([]), "a missing required argument is an error")
check(fails(["--nope", "x"]), "an unknown option is an error")
check(fails(["--count", "many", "x"]), "an option value of the wrong type is an error")

let help = Greet.helpMessage()
check(help.contains("--count") && help.contains("Who to greet."), "the help lists the declared options and the argument help")
check(ExitCode.success.rawValue == 0 && ExitCode.failure.rawValue == 1 && ExitCode.validationFailure.rawValue == 64, "the exit codes")
if failures == 0 { print("PASS: argumentParserInternal") }
exit(failures == 0 ? 0 : 1)
