// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

public protocol EventPredicateExpression<Output>: PredicateExpression {}

extension PredicateExpressions.Equal: EventPredicateExpression
where LHS: EventPredicateExpression, RHS: EventPredicateExpression {}

extension PredicateExpressions.NotEqual: EventPredicateExpression
where LHS: EventPredicateExpression, RHS: EventPredicateExpression {}

extension PredicateExpressions.Comparison: EventPredicateExpression
where LHS: EventPredicateExpression, RHS: EventPredicateExpression {}

extension PredicateExpressions.KeyPath: EventPredicateExpression where Root: EventPredicateExpression {}

extension PredicateExpressions.Value: EventPredicateExpression {}

extension PredicateExpressions.Variable: EventPredicateExpression {}
