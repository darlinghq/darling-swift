// URL(string:encodingInvalidCharacters:) through the Foundation overlay, under Darling.
// Expected values were observed on macOS 26.1.
import Foundation

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

// (input, absoluteString, path, query, fragment) with encodingInvalidCharacters: true; all percent-encoded.
let cases: [(String, String, String, String?, String?)] = [
    ("a b#frag", "a%20b#frag", "a%20b", nil, "frag"),
    ("http://h/p q?x=1 2#f g", "http://h/p%20q?x=1%202#f%20g", "/p%20q", "x=1%202", "f%20g"),
    ("http://h/100%", "http://h/100%25", "/100%25", nil, nil),
    ("http://h/100%zz", "http://h/100%25zz", "/100%25zz", nil, nil),
    ("http://h/%41", "http://h/%41", "/%41", nil, nil),
    ("http://h/a?b?c#d#e", "http://h/a?b?c#d%23e", "/a", "b?c", "d%23e"),
    ("http://h/\u{E4}", "http://h/%C3%A4", "/%C3%A4", nil, nil),
    ("http://h/[x]", "http://h/%5Bx%5D", "/%5Bx%5D", nil, nil),
    ("#only", "#only", "", nil, "only"),
    ("http://h/a;b", "http://h/a;b", "/a;b", nil, nil),
]
for (input, abs, path, query, fragment) in cases {
    guard let url = URL(string: input, encodingInvalidCharacters: true) else {
        check(false, "\(input) parses")
        continue
    }
    check(url.absoluteString == abs, "\(input): absoluteString \(url.absoluteString)")
    check(url.path(percentEncoded: true) == path, "\(input): path \(url.path(percentEncoded: true))")
    check(url.query(percentEncoded: true) == query, "\(input): query \(String(describing: url.query(percentEncoded: true)))")
    check(url.fragment(percentEncoded: true) == fragment, "\(input): fragment \(String(describing: url.fragment(percentEncoded: true)))")
}

// With false, input containing an invalid character is nil; valid input parses the same.
for input in ["a b#frag", "http://h/p q?x=1 2#f g", "http://h/100%", "http://h/100%zz", "http://h/a?b?c#d#e",
              "http://h/\u{E4}", "http://h/[x]", ""] {
    check(URL(string: input, encodingInvalidCharacters: false) == nil, "false: \(input) is nil")
}
check(URL(string: "http://h/%41", encodingInvalidCharacters: false)?.absoluteString == "http://h/%41", "false: valid escape")
check(URL(string: "http://h/a;b", encodingInvalidCharacters: false)?.absoluteString == "http://h/a;b", "false: ';' in path is valid")
check(URL(string: "#only", encodingInvalidCharacters: false)?.fragment == "only", "false: #only")
check(URL(string: "", encodingInvalidCharacters: true) == nil, "true: empty string is nil")

print(failures == 0 ? "PASS: url encoding invalid" : "FAILED: \(failures)")
exit(failures == 0 ? 0 : 1)
