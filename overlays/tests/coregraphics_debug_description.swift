// CGPoint, CGSize and CGRect debugDescription from the CoreGraphics overlay under Darling.
import CoreGraphics

func check(_ condition: @autoclosure () -> Bool, _ message: String) {
    if !condition() { fatalError(message) }
}

check(CGPoint(x: 1, y: 2).debugDescription == "(1.0, 2.0)", "point description")
check(CGSize(width: 3, height: 4).debugDescription == "(3.0, 4.0)", "size description")
check(CGRect(x: 1, y: 2, width: 3, height: 4).debugDescription == "(1.0, 2.0, 3.0, 4.0)", "rect description")
