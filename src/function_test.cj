package cjexpr

import std.unittest.*
import std.unittest.testmacro.*

@Test
class FunctionTests {
    @TestCase
    func absoluteValueOfExpression() {
        @Expect(evaluate("abs(2 - 7.5)"), 5.5)
        @Expect(evaluate("abs(-0) + abs(3)"), 3.0)
    }

    @TestCase
    func squareRootAtZeroAndOfFraction() {
        @Expect(evaluate("sqrt(0)"), 0.0)
        @Expect(evaluate("sqrt(2.5e-1)"), 0.5)
        @Expect(evaluate("sqrt(3^2 + 4^2)"), 5.0)
    }

    @TestCase
    func extremaConsiderEveryArgument() {
        @Expect(evaluate("min(8, 8)"), 8.0)
        @Expect(evaluate("min(2+5, 3*4)"), 7.0)
        @Expect(evaluate("min(8, -3, 1, 0)"), -3.0)
        @Expect(evaluate("max(-10, -4, -9)"), -4.0)
    }

    @TestCase
    func nestedCallsRespectOperatorPrecedence() {
        @Expect(evaluate("-sqrt(9)^2 + 2 * max(1, min(8, 3+1), abs(-2))"), -1.0)
        @Expect(evaluate("2^min(4, 3)"), 8.0)
    }

    @TestCase
    func bareFunctionNamesCanStillBeVariables() {
        let ev = Evaluator()
        ev.bindAll([("abs", -5.0), ("min", 7.0), ("sqrt", 4.0)])
        @Expect(ev.evaluate("min + abs(abs) + min(min, sqrt)"), 16.0)
    }

    @TestCase
    func manyArgumentsConsumeOneNestingLevel() {
        let text = StringBuilder("max(0")
        for (_ in 0..1000) { text.append(", 1") }
        text.append(", 2)")
        @Expect(evaluate(text.toString()), 2.0)
    }

    @TestCase
    func nestingLimitIncludesCallsAndGroups() {
        let prefix = StringBuilder()
        let suffix = StringBuilder()
        for (_ in 0..64) {
            prefix.append("abs(")
            suffix.append(")")
        }
        let start = prefix.toString()
        let end = suffix.toString()
        @Expect(evaluate(start + "-1" + end), 1.0)
        checkError(start + "(1)" + end, "NESTING_LIMIT", 1, 257)
    }

    @TestCase
    func tooFewArgumentsPointAtFunctionName() {
        checkError("sqrt()", "INVALID_ARITY", 1, 1)
        checkError("1 + min()", "INVALID_ARITY", 1, 5)
        checkError("max(1)", "INVALID_ARITY", 1, 1)
    }

    @TestCase
    func extraArgumentsFailBeforeEvaluation() {
        let error = captureError({ => CompiledExpression("1 +\r\n  abs(1/0, 2)") })
        @Expect(error.code, "INVALID_ARITY")
        @Expect(error.line, 2)
        @Expect(error.column, 3)
        checkError("sqrt(1, 2)", "INVALID_ARITY", 1, 1)
    }

    @TestCase
    func functionNamesAreCaseSensitive() {
        checkError("2 * Sqrt(4)", "UNKNOWN_FUNCTION", 1, 5)
        checkError("min(3,\n MAX(2, 4))", "UNKNOWN_FUNCTION", 2, 2)
    }

    @TestCase
    func missingArgumentPointsAtSeparatorOrClose() {
        checkError("max(1,)", "EXPECTED_OPERAND", 1, 7)
        checkError("min(,1)", "EXPECTED_OPERAND", 1, 5)
        checkError("max(1,,2)", "EXPECTED_OPERAND", 1, 7)
    }

    @TestCase
    func commasBelongToCallsAndParenthesesMustMatch() {
        checkError("1,2", "UNEXPECTED_COMMA", 1, 2)
        checkError("max((1,2),3)", "UNEXPECTED_COMMA", 1, 7)
        checkError("abs(1 + min(2,3)", "MISSING_CLOSE", 1, 4)
        checkError("sqrt(-1) +", "EXPECTED_OPERAND", 1, 11)
    }

    @TestCase
    func negativeRadicandPointsAtNestedCall() {
        checkError("max(2,\n  sqrt(1-2))", "SQRT_DOMAIN", 2, 3)
    }

    @TestCase
    func argumentsAreEvaluatedFromLeftToRight() {
        checkError("min(unknown, sqrt(-1))", "UNKNOWN_VARIABLE", 1, 5)
        checkError("min(1, 3/0)", "DIVISION_BY_ZERO", 1, 9)
    }

    @TestCase
    func variableQueriesOnlyIncludeOperands() {
        let formula = CompiledExpression("max(price - discount, 0) + sqrt(price * rate)")
        let ev = Evaluator()
        ev.bind("price", 9.0)
        @Expect(formula.variableNames(), ["price", "discount", "rate"])
        @Expect(formula.missingVariables(ev), ["discount", "rate"])
    }

    @TestCase
    func asyncCallsKeepTheirOriginalBindings() {
        let ev = Evaluator()
        let text = "max(0, price * qty - discount)"
        let formula = CompiledExpression(text)
        ev.bindAll([("price", 5.0), ("qty", 3.0), ("discount", 2.0)])
        let direct = ev.evaluateAsync(text)
        let compiled = formula.evaluateAsync(ev)
        ev.bind("discount", 20.0)
        @Expect(direct.get(), 13.0)
        @Expect(compiled.get(), 13.0)
        @Expect(formula.evaluate(ev), 0.0)
    }

    @TestCase
    func compiledCallRecoversAfterDomainError() {
        let ev = Evaluator()
        let formula = CompiledExpression("1 + sqrt(x)")
        ev.bind("x", -1.0)
        let task = formula.evaluateAsync(ev)
        ev.bind("x", 16.0)
        let error = captureError({ => task.get() })
        @Expect(error.code, "SQRT_DOMAIN")
        @Expect(error.column, 5)
        @Expect(formula.evaluate(ev), 5.0)
    }
}
