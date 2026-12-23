package expression_example

import cjexpr.*

main() {
    println("2 + 3 * 4 = ${evaluate("2 + 3 * 4")}")
    println("2^3^2 = ${evaluate("2^3^2")}")

    let calculator = Evaluator()
    let total = CompiledExpression("price * count")
    println("订单公式的变量 = ${String.join(total.variableNames(), delimiter: ", ")}")
    calculator.bind("price", 12.5)
    println("还需填写 = ${String.join(total.missingVariables(calculator), delimiter: ", ")}")
    calculator.bind("count", 4.0)
    let pending = total.evaluateAsync(calculator)
    calculator.bindAll([("price", 15.0), ("count", 6.0)])
    println("提交任务时的总价 = ${pending.get()}")
    println("更新单价和数量后的总价 = ${total.evaluate(calculator)}")

    let payable = CompiledExpression("max(0, price * count - discount)")
    calculator.bind("discount", 100.0)
    println("优惠超过总价时的应付金额 = ${payable.evaluate(calculator)}")
    println("直角边为 3 和 4 的斜边长 = ${evaluate("sqrt(3^2 + 4^2)")}")

    try {
        println(calculator.evaluate("price / (count - 6)"))
    } catch (e: ExprException) {
        println("${e.code}  ${e.message}")
    }
}
