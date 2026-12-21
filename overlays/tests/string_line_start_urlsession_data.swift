import Foundation

var failures = 0
func check(_ ok: Bool, _ what: String) {
  if !ok {
    failures += 1
    fputs("FAIL \(what)\n", stderr)
  }
}

// StringProtocol.getLineStart(_:end:contentsEnd:for:) and getParagraphStart(_:end:contentsEnd:for:) report the
// start, the end (after the terminator) and the contents end (before the terminator) of the lines or paragraphs
// that touch the range, as String.Index values.
let text = "first\nsecond line\r\nthird\u{2029}fourth"

func lineInfo(_ s: String, _ r: Range<String.Index>) -> (String, String, String) {
  var start = s.startIndex, end = s.startIndex, contentsEnd = s.startIndex
  s.getLineStart(&start, end: &end, contentsEnd: &contentsEnd, for: r)
  return (String(s[start..<end]), String(s[start..<contentsEnd]), String(s[contentsEnd..<end]))
}

func paragraphInfo(_ s: String, _ r: Range<String.Index>) -> (String, String, String) {
  var start = s.startIndex, end = s.startIndex, contentsEnd = s.startIndex
  s.getParagraphStart(&start, end: &end, contentsEnd: &contentsEnd, for: r)
  return (String(s[start..<end]), String(s[start..<contentsEnd]), String(s[contentsEnd..<end]))
}

do {
  let i = text.index(text.startIndex, offsetBy: 8)  // inside "second line"
  let (whole, contents, terminator) = lineInfo(text, i..<i)
  check(whole == "second line\r\n", "1a.lineWhole \(whole.debugDescription)")
  check(contents == "second line", "1a.lineContents \(contents.debugDescription)")
  check(terminator == "\r\n", "1a.lineTerminator \(terminator.debugDescription)")

  let first = lineInfo(text, text.startIndex..<text.startIndex)
  check(first.0 == "first\n" && first.1 == "first" && first.2 == "\n", "1b.firstLine")

  // a range crossing a line break covers both lines
  let a = text.index(text.startIndex, offsetBy: 3)
  let b = text.index(text.startIndex, offsetBy: 9)
  let both = lineInfo(text, a..<b)
  check(both.0 == "first\nsecond line\r\n", "1c.twoLines \(both.0.debugDescription)")

  // the same range through the NSString API
  var s = 0, e = 0, c = 0
  (text as NSString).getLineStart(&s, end: &e, contentsEnd: &c, for: NSRange(location: 8, length: 0))
  check(text.utf16.index(text.utf16.startIndex, offsetBy: s) == text.utf16.index(text.utf16.startIndex, offsetBy: 6), "1d.matchesNSStringStart")
  check(e == 19 && c == 17, "1d.matchesNSStringEnds \(e) \(c)")
}

do {
  // U+2029 ends a paragraph but a line too; "\n" ends both
  let i = text.index(text.startIndex, offsetBy: 21)  // inside "third"
  let p = paragraphInfo(text, i..<i)
  check(p.0 == "third\u{2029}" && p.1 == "third" && p.2 == "\u{2029}", "2a.paragraph \(p.0.debugDescription)")

  let last = paragraphInfo(text, text.index(before: text.endIndex)..<text.endIndex)
  check(last.0 == "fourth" && last.1 == "fourth" && last.2 == "", "2b.lastParagraphWithoutTerminator")

  // an empty string has one empty line
  let empty = ""
  let z = lineInfo(empty, empty.startIndex..<empty.endIndex)
  check(z.0.isEmpty && z.1.isEmpty && z.2.isEmpty, "2c.emptyString")

  // a Substring is a StringProtocol too, and its indices are those of the base string
  let sub = text[text.index(text.startIndex, offsetBy: 6)...]
  var st = sub.startIndex, en = sub.startIndex, ce = sub.startIndex
  sub.getLineStart(&st, end: &en, contentsEnd: &ce, for: sub.startIndex..<sub.startIndex)
  check(String(sub[st..<ce]) == "second line", "2d.substring")
}

// URLSession.data(from:delegate:) is the URL-taking counterpart of data(for:delegate:): it makes the same request
// (a GET) from the URL. A URL with a scheme nobody handles fails the same way through both forms, with
// NSURLErrorUnsupportedURL, which needs no network.
let sem = DispatchSemaphore(value: 0)
Task {
  let url = URL(string: "nosuchscheme://example.invalid/x")!
  var codeFrom = 0, codeFor = 0
  do {
    _ = try await URLSession.shared.data(from: url)
    check(false, "3a.fromURL should throw")
  } catch {
    codeFrom = error._code
    check(error._domain == NSURLErrorDomain, "3a.domain")
  }
  do {
    _ = try await URLSession.shared.data(for: URLRequest(url: url))
    check(false, "3b.forRequest should throw")
  } catch {
    codeFor = error._code
  }
  check(codeFrom == NSURLErrorUnsupportedURL, "3c.unsupportedURL \(codeFrom)")
  check(codeFrom == codeFor, "3d.sameAsRequestForm \(codeFrom) \(codeFor)")
  sem.signal()
}
sem.wait()

if failures > 0 {
  fputs("string line start / URLSession data(from:) FAILED (\(failures) failures)\n", stderr)
  exit(1)
}
print("string line start / URLSession data(from:) ALL PASSED")
