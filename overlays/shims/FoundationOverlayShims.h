// Declarations the Foundation overlay needs that Apple's public headers do not carry. Darling implements all of them
// (src/NSExpression.m, src/NSKeyPathExpression.m in darling-foundation).

#import <Foundation/NSExpression.h>

NS_ASSUME_NONNULL_BEGIN

@interface NSExpression (DarlingOverlayShims)
+ (nullable NSExpression *)expressionForSymbolicString:(NSString *)string;
// Returns a retained key path specifier expression (new family); upstream spells it _newKeyPathExpression(for:).
+ (NSExpression *)_newKeyPathExpressionForString:(NSString *)string NS_SWIFT_NAME(_newKeyPathExpression(for:));
@end

@interface NSKeyPathExpression : NSExpression
- (instancetype)initWithOperand:(NSExpression *)operand andKeyPath:(NSExpression *)keyPath;
@end

NS_ASSUME_NONNULL_END
