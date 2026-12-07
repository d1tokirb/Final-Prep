import Foundation

struct PointTrap: Identifiable {
    let problems: [String]
    let trap: String
    let fix: String
    var id: String { problems.joined(separator: ",") }
    var label: String { problems.joined(separator: ", ") }

    /// Whether this trap belongs on the screen for `key`. A whole problem ("14") shows the traps of its parts.
    func applies(to key: String) -> Bool {
        let ref = ProblemRef(key)
        return problems.contains { trapKey in
            let trapRef = ProblemRef(trapKey)
            if trapKey == key { return true }
            guard trapRef.number == ref.number else { return false }
            return ref.part == nil || trapRef.part == nil
        }
    }
}

struct ToolkitSection: Identifiable {
    let title: String
    let points: [String]
    var id: String { title }
}

struct Flashcard: Identifiable, Hashable {
    let front: String
    let back: String
    let topic: String
    var id: String { topic + "|" + front }
}

struct CalculatorProblem: Identifiable {
    let number: Int
    let name: String
    let setup: String
    let result: String
    let retryIdea: String
    var id: Int { number }
}

struct ExamStep: Identifiable {
    let title: String
    let detail: String
    var id: String { title }
}

struct ChecklistItem: Identifiable {
    let id: String
    let text: String
}

enum Reference {
    // MARK: Point traps

    static let traps: [PointTrap] = [
        PointTrap(problems: ["1f"], trap: "Dividing both sides by x loses the solution x = 0",
                  fix: "Move everything to one side and factor"),
        PointTrap(problems: ["1g", "1i", "1k"], trap: "Squaring or clearing denominators can create false solutions",
                  fix: "Plug every answer into the original equation"),
        PointTrap(problems: ["1j"], trap: "An even numerator in the exponent (2/3) gives two answers",
                  fix: "Raise both sides to the 3/2 power and keep plus and minus"),
        PointTrap(problems: ["1e"], trap: "The discriminant is negative",
                  fix: "Write \"no real solutions\" instead of forcing an answer"),
        PointTrap(problems: ["3c"], trap: "The quadratic is never zero or negative",
                  fix: "The answer is the empty set, not an interval"),
        PointTrap(problems: ["3d"], trap: "The denominator is zero at x = 9",
                  fix: "Use a parenthesis at 9 and a bracket at the numerator's zero"),
        PointTrap(problems: ["4b"], trap: "The given line is vertical",
                  fix: "The parallel is x = 5 and the perpendicular is y = -7"),
        PointTrap(problems: ["8c"], trap: "A square root and a denominator both restrict the domain",
                  fix: "List both conditions, then combine them in interval notation"),
        PointTrap(problems: ["14e", "15e", "18c", "18d"],
                  trap: "The domain comes from the original functions, not the simplified result",
                  fix: "Write down the restrictions before simplifying anything"),
        PointTrap(problems: ["13e"], trap: "sqrt(6 - x) is a reflection across the y-axis, then a shift right 6",
                  fix: "Rewrite as sqrt(-(x - 6)) before graphing"),
        PointTrap(problems: ["22b"], trap: "The inverse takes its domain from the original function's range",
                  fix: "State the domain of the inverse next to the formula"),
        PointTrap(problems: ["27b"], trap: "The dividend is missing x^2 and x terms",
                  fix: "Insert 0x^2 and 0x before dividing"),
        PointTrap(problems: ["33"], trap: "The numerator and denominator share a factor",
                  fix: "Factor first, since that gives a hole and not an asymptote"),
        PointTrap(problems: ["43c"], trap: "The exponent is negative",
                  fix: "Take ln of both sides and track the minus sign"),
        PointTrap(problems: ["48a"], trap: "Substituting gives a cubic with three solutions",
                  fix: "Find x, then plug each x back in to get its y"),
        PointTrap(problems: ["49b"], trap: "The variables cancel and leave a false statement",
                  fix: "A false statement means no solution; a true one means infinitely many"),
        PointTrap(problems: ["50"], trap: "3 hours 45 minutes is not 3.45 hours",
                  fix: "Convert to 3.75 hours, then use distance = rate x time with plane and wind speeds"),
    ]

    static func traps(for key: String) -> [PointTrap] { traps.filter { $0.applies(to: key) } }

    // MARK: Sketch checklist

    static let sketchChecklist = [
        "Intercepts",
        "Asymptotes or endpoints",
        "End behavior",
        "Open versus closed circles",
    ]

    static let sketchRule = "Draw the graph, then compare it to the key on these four things. Fix every mismatch before moving on."

    // MARK: Calculator problems

    static let calculatorProblems: [CalculatorProblem] = [
        CalculatorProblem(number: 44, name: "Doubling time",
                          setup: "2000 = 1000e^(0.014t), so t = ln(2) / 0.014",
                          result: "49.51 years",
                          retryIdea: "Redo with a 3% rate: t = ln(2) / 0.03"),
        CalculatorProblem(number: 45, name: "Interest rate",
                          setup: "1005 = 300e^(10r), so r = ln(1005/300) / 10",
                          result: "12.09%, continuous compounding",
                          retryIdea: "Redo with 5 years: r = ln(1005/300) / 5"),
        CalculatorProblem(number: 46, name: "Half-life",
                          setup: "A = 11(1/2)^(1000/1599)",
                          result: "7.13 g",
                          retryIdea: "Redo with 500 years or a 20 g start"),
    ]

    static let calculatorTips = [
        "Put parentheses around the whole numerator and the whole exponent, for example ln(2) / 0.014 and (1/2)^(1000/1599).",
        "Do not round until the final step, then round to the place the question asks for.",
        "Convert the rate to a percent last, after dividing by the years.",
        "Confirm the calculator is in the mode the class uses before the exam starts.",
        "Write the formula before typing numbers.",
    ]

    // MARK: Exam day

    static let examStrategy: [ExamStep] = [
        ExamStep(title: "Scan first (2 min)", detail: "Read the whole exam and mark problems as quick, medium or long."),
        ExamStep(title: "Take the quick ones first",
                 detail: "Equations, function evaluation, domain, lines and log rules are fast points. Bank them before the sketches."),
        ExamStep(title: "Do sketches in a fixed order",
                 detail: "Axes and intercepts, asymptotes or endpoints, two or three extra points, then draw. Label every key point."),
        ExamStep(title: "Show setup on every problem",
                 detail: "Write the formula or the substitution line, because partial credit depends on it."),
        ExamStep(title: "Stuck for more than 3 minutes: skip and mark it",
                 detail: "Come back after the quick problems."),
        ExamStep(title: "Calculator questions last",
                 detail: "Do 44 to 46 at the end with a clear head, writing each formula before typing it."),
        ExamStep(title: "Final check (10 min)",
                 detail: "Verify solutions in the original equation, recheck interval notation and endpoints, and make sure each sketch matches its asymptotes."),
    ]

    static let nightBefore: [ChecklistItem] = [
        ChecklistItem(id: "night.mock", text: "Finish the mock by early evening"),
        ChecklistItem(id: "night.reread", text: "Reread the error log and the Point Traps once"),
        ChecklistItem(id: "night.pack", text: "Pack a charged calculator and spare pencils"),
        ChecklistItem(id: "night.sleep", text: "Sleep at the usual time"),
        ChecklistItem(id: "night.nonew", text: "Do not start new problems"),
    ]

    static let morningOf: [ChecklistItem] = [
        ChecklistItem(id: "morning.eat", text: "Eat"),
        ChecklistItem(id: "morning.warmup", text: "Do two warm-up problems already known, then stop"),
        ChecklistItem(id: "morning.errorlog", text: "Skim the error log in the last 10 minutes before the exam"),
    ]

    // MARK: Rules shown in phases

    static let coldRule = "Do the first part of each problem with no notes."
    static let triageRule = "After a Right, skip the remaining parts of that problem. After a Shaky or Wrong, do every part."

    // MARK: Toolkit

    static let toolkit: [ToolkitSection] = [
        ToolkitSection(title: "Powers to know cold", points: [
            "Squares 1 to 20, cubes 1 to 10, powers of 2 up to 2^10, powers of 3 up to 3^5, and 5^3 = 125.",
            "Problem 39 is entirely about spotting that 64, 16 and 36 are powers of a smaller number.",
        ]),
        ToolkitSection(title: "Log facts", points: [
            "log_b(1) = 0, log_b(b) = 1, log_b(b^x) = x",
            "ln(e) = 1, ln(1) = 0, e^(ln x) = x",
        ]),
        ToolkitSection(title: "Fractional exponents", points: [
            "x^(1/3) is a cube root, and x^(2/3) is the cube root squared.",
            "Problems 1h, 1j and 51 depend on this.",
        ]),
        ToolkitSection(title: "Factoring patterns", points: [
            "Difference of squares, sum and difference of cubes (27b), factoring by grouping (2c), and trinomials where the leading coefficient is not 1.",
        ]),
        ToolkitSection(title: "Substitution", points: [
            "A quartic with only x^4 and x^2 terms (2b) becomes a quadratic with u = x^2.",
            "Problem 1h works the same way with u = x^(1/3).",
        ]),
        ToolkitSection(title: "Rational Root Theorem", points: [
            "List the plus and minus factors of the constant over the factors of the leading coefficient, then test the small ones first with synthetic division (28, 29).",
        ]),
        ToolkitSection(title: "Completing the square with fractions", points: [
            "Use h = -b / 2a for the vertex, and practice 24, 25b, 35b and 52 until the fractions stop slowing you down.",
        ]),
        ToolkitSection(title: "Exact answers only", points: [
            "Leave results as fractions, radicals or ln expressions.",
            "Problem 43 asks for decimal estimates too, and the key lists them (for example 2.653 for 43b). Practice the exact form first, and ask the professor whether decimals are expected when no calculator is allowed.",
        ]),
        ToolkitSection(title: "Check work without a calculator", points: [
            "Plug solutions back into the original equation (required for radical and rational equations).",
            "Test one point in every interval of an inequality.",
            "Confirm each sketch hits its intercepts.",
        ]),
    ]

    // MARK: Flashcards

    static func superscript(_ n: Int) -> String {
        let map: [Character: Character] = ["0": "⁰", "1": "¹", "2": "²", "3": "³", "4": "⁴",
                                           "5": "⁵", "6": "⁶", "7": "⁷", "8": "⁸", "9": "⁹"]
        return String(String(n).map { map[$0] ?? $0 })
    }

    static let flashcards: [Flashcard] = {
        var cards: [Flashcard] = []
        for n in 1...20 { cards.append(Flashcard(front: "\(n)²", back: "\(n * n)", topic: "Squares")) }
        for n in 1...10 { cards.append(Flashcard(front: "\(n)³", back: "\(n * n * n)", topic: "Cubes")) }
        var power = 1
        for n in 1...10 {
            power *= 2
            cards.append(Flashcard(front: "2\(Reference.superscript(n))", back: "\(power)", topic: "Powers of 2"))
        }
        power = 1
        for n in 1...5 {
            power *= 3
            cards.append(Flashcard(front: "3\(Reference.superscript(n))", back: "\(power)", topic: "Powers of 3"))
        }
        cards.append(Flashcard(front: "5³", back: "125", topic: "Powers"))
        cards += [
            Flashcard(front: "64 is a power of…", back: "2⁶ = 4³ = 8²", topic: "Spot the power (39)"),
            Flashcard(front: "16 is a power of…", back: "2⁴ = 4²", topic: "Spot the power (39)"),
            Flashcard(front: "36 is a power of…", back: "6²", topic: "Spot the power (39)"),
            Flashcard(front: "log₆₄(4)", back: "1/3, since 64^(1/3) = 4", topic: "Spot the power (39)"),
            Flashcard(front: "log₄(1/16)", back: "−2, since 4⁻² = 1/16", topic: "Spot the power (39)"),
            Flashcard(front: "log_b(1)", back: "0", topic: "Log facts"),
            Flashcard(front: "log_b(b)", back: "1", topic: "Log facts"),
            Flashcard(front: "log_b(bˣ)", back: "x", topic: "Log facts"),
            Flashcard(front: "ln(e)", back: "1", topic: "Log facts"),
            Flashcard(front: "ln(1)", back: "0", topic: "Log facts"),
            Flashcard(front: "e^(ln x)", back: "x", topic: "Log facts"),
            Flashcard(front: "x^(1/3)", back: "The cube root of x", topic: "Fractional exponents"),
            Flashcard(front: "x^(2/3)", back: "(cube root of x)², the cube root squared", topic: "Fractional exponents"),
            Flashcard(front: "8^(2/3)", back: "(∛8)² = 2² = 4", topic: "Fractional exponents"),
            Flashcard(front: "a² − b²", back: "(a − b)(a + b)", topic: "Factoring"),
            Flashcard(front: "a³ + b³", back: "(a + b)(a² − ab + b²)", topic: "Factoring"),
            Flashcard(front: "a³ − b³", back: "(a − b)(a² + ab + b²)", topic: "Factoring"),
            Flashcard(front: "x³ − 27", back: "(x − 3)(x² + 3x + 9)", topic: "Factoring"),
            Flashcard(front: "Group: x³ + 2x² + 7x + 14", back: "x²(x + 2) + 7(x + 2) = (x + 2)(x² + 7)", topic: "Factoring"),
            Flashcard(front: "6x² + x − 2", back: "(2x − 1)(3x + 2)", topic: "Factoring"),
            Flashcard(front: "x⁴ + 7x² − 144 = 0", back: "u = x²: u² + 7u − 144 = (u + 16)(u − 9) = 0", topic: "Substitution"),
            Flashcard(front: "3x^(1/3) + 4x^(2/3) = 7", back: "u = x^(1/3): 4u² + 3u − 7 = 0", topic: "Substitution"),
            Flashcard(front: "Rational root candidates", back: "± (factors of the constant) / (factors of the leading coefficient)", topic: "Rational Root Theorem"),
            Flashcard(front: "Vertex of ax² + bx + c", back: "h = −b / 2a, then k = f(h)", topic: "Completing the square"),
            Flashcard(front: "Exact form of 5eˣ = 71", back: "x = ln(71/5)", topic: "Exact answers"),
            Flashcard(front: "Checking a radical or rational equation", back: "Plug every solution into the original equation", topic: "Check work"),
            Flashcard(front: "Checking an inequality", back: "Test one point in every interval", topic: "Check work"),
        ]
        return cards
    }()
}
