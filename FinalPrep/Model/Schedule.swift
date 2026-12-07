import Foundation

// All schedule data lives in this file so it is easy to edit.

enum DayKind: String {
    case study, mock, exam
}

/// Which earlier misses come back in a day's warm-up redo queue.
struct RedoRule {
    /// Days whose Wrong or Shaky marks are redone.
    var fromDays: [String]
    /// Also include anything whose latest mark on an earlier day is still Wrong or Shaky.
    var includeOutstanding: Bool

    static let noRedo = RedoRule(fromDays: [], includeOutstanding: false)
}

struct StudyDay: Identifiable, Hashable {
    let id: String          // "2026-12-07"
    let shortTitle: String  // "Mon 12/7"
    let focus: String
    let review: [String]
    let warmUp: [String]
    let warmUpNote: String
    let redo: RedoRule
    let kind: DayKind
    let targetMinutes: Int

    static func == (lhs: StudyDay, rhs: StudyDay) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }

    var date: Date { Schedule.date(from: id) }

    var weekday: String { String(shortTitle.prefix(3)) }
    var monthDay: String { String(shortTitle.dropFirst(4)) }

    var targetText: String {
        guard targetMinutes > 0 else { return "Exam day" }
        let hours = Double(targetMinutes) / 60
        return hours == hours.rounded() ? "\(Int(hours)) h target" : String(format: "%.1f h target", hours)
    }
}

enum Schedule {
    static let examDayID = "2026-12-16"
    static let mockDayID = "2026-12-15"

    static let days: [StudyDay] = [
        StudyDay(id: "2026-12-07", shortTitle: "Mon 12/7",
                 focus: "Functions I: evaluation, domain, operations, composition",
                 review: ["6", "7", "8", "14", "15", "16", "17", "18", "19"],
                 warmUp: ["1a", "1b"],
                 warmUpNote: "Do 1a and 1b cold, as a diagnostic.",
                 redo: .noRedo, kind: .study, targetMinutes: 90),
        StudyDay(id: "2026-12-08", shortTitle: "Tue 12/8",
                 focus: "Graph reading, piecewise sketches, transformations",
                 review: ["9", "10", "11", "12", "13"],
                 warmUp: ["1c", "1d"],
                 warmUpNote: "1c and 1d, plus redo Monday's misses.",
                 redo: RedoRule(fromDays: ["2026-12-07"], includeOutstanding: true),
                 kind: .study, targetMinutes: 90),
        StudyDay(id: "2026-12-09", shortTitle: "Wed 12/9",
                 focus: "Inverses and parabolas",
                 review: ["20", "21", "22", "23", "24", "25"],
                 warmUp: ["1e", "1f"],
                 warmUpNote: "1e and 1f, plus redo misses.",
                 redo: RedoRule(fromDays: ["2026-12-08"], includeOutstanding: true),
                 kind: .study, targetMinutes: 90),
        StudyDay(id: "2026-12-10", shortTitle: "Thu 12/10",
                 focus: "Polynomial graphs, long division, zeros, complex solutions",
                 review: ["26", "27", "28", "29", "2"],
                 warmUp: ["1g", "1h"],
                 warmUpNote: "1g and 1h, plus redo misses.",
                 redo: RedoRule(fromDays: ["2026-12-09"], includeOutstanding: true),
                 kind: .study, targetMinutes: 90),
        StudyDay(id: "2026-12-11", shortTitle: "Fri 12/11",
                 focus: "Rational functions and circles",
                 review: ["30", "31", "32", "33", "34", "35"],
                 warmUp: ["1i", "1j"],
                 warmUpNote: "1i and 1j, plus redo misses.",
                 redo: RedoRule(fromDays: ["2026-12-10"], includeOutstanding: true),
                 kind: .study, targetMinutes: 90),
        StudyDay(id: "2026-12-12", shortTitle: "Sat 12/12",
                 focus: "Exponential and log basics and graphs",
                 review: ["36", "37", "38", "39", "40", "41", "42"],
                 warmUp: ["1k"],
                 warmUpNote: "1k, plus redo misses.",
                 redo: RedoRule(fromDays: ["2026-12-11"], includeOutstanding: true),
                 kind: .study, targetMinutes: 120),
        StudyDay(id: "2026-12-13", shortTitle: "Sun 12/13",
                 focus: "Exponential equations, the three calculator problems, first systems",
                 review: ["43", "44", "45", "46", "47", "48"],
                 warmUp: [],
                 warmUpNote: "Redo every miss from Mon to Thu.",
                 redo: RedoRule(fromDays: ["2026-12-07", "2026-12-08", "2026-12-09", "2026-12-10"],
                                includeOutstanding: false),
                 kind: .study, targetMinutes: 120),
        StudyDay(id: "2026-12-14", shortTitle: "Mon 12/14",
                 focus: "Systems, word problem, simplifying, inequalities, lines",
                 review: ["49", "50", "51", "52", "3", "4", "5"],
                 warmUp: [],
                 warmUpNote: "Redo every miss from Fri to Sun.",
                 redo: RedoRule(fromDays: ["2026-12-11", "2026-12-12", "2026-12-13"],
                                includeOutstanding: false),
                 kind: .study, targetMinutes: 90),
        StudyDay(id: mockDayID, shortTitle: "Tue 12/15",
                 focus: "Timed mock final, then fix what it exposes",
                 review: [],
                 warmUp: [],
                 warmUpNote: "None, the mock is the session.",
                 redo: .noRedo, kind: .mock, targetMinutes: 90),
        StudyDay(id: examDayID, shortTitle: "Wed 12/16",
                 focus: "Final exam",
                 review: [],
                 warmUp: [],
                 warmUpNote: "",
                 redo: .noRedo, kind: .exam, targetMinutes: 0),
    ]

    /// The nine study days (everything before exam day).
    static var studyDays: [StudyDay] { days.filter { $0.kind != .exam } }

    static func day(_ id: String) -> StudyDay? { days.first { $0.id == id } }

    static func index(of dayID: String) -> Int { days.firstIndex { $0.id == dayID } ?? 0 }

    static func date(from id: String) -> Date {
        let parts = id.split(separator: "-").compactMap { Int($0) }
        var comps = DateComponents()
        comps.year = parts[0]
        comps.month = parts[1]
        comps.day = parts[2]
        return Calendar.current.date(from: comps) ?? Date()
    }

    /// The schedule day matching `date`, clamped to the first day before the plan and exam day after it.
    static func dayID(for date: Date) -> String {
        let calendar = Calendar.current
        let start = calendar.startOfDay(for: date)
        if let match = days.first(where: { calendar.isDate($0.date, inSameDayAs: start) }) {
            return match.id
        }
        return start < days[0].date ? days[0].id : examDayID
    }

    static func defaultPhaseMinutes(_ phase: StudyPhase) -> Int {
        switch phase {
        case .warmUp: 10
        case .coldAttempt: 60
        case .triage: 5
        case .errorLog: 10
        }
    }

    static func defaultMockStepMinutes(_ step: MockStep) -> Int? {
        switch step {
        case .triage: 5
        case .errorLog: 10
        default: nil
        }
    }
}

// MARK: - Problems

/// A problem key such as "6", "1a" or "26b", split into its number and part.
struct ProblemRef: Hashable {
    let key: String
    let number: Int
    let part: String?

    init(_ key: String) {
        self.key = key
        let digits = key.prefix { $0.isNumber }
        number = Int(digits) ?? 0
        let rest = key.dropFirst(digits.count)
        part = rest.isEmpty ? nil : String(rest)
    }

    var title: String { "Problem \(key)" }

    /// Parts to tick off when the item is a whole problem; empty for a single part.
    var checklistParts: [String] { part == nil ? ProblemCatalog.parts(for: number) : [] }

    var isCalculator: Bool { ProblemCatalog.calculatorProblems.contains(number) }
    var isSketch: Bool { ProblemCatalog.sketchProblems.contains(number) }
}

enum ProblemCatalog {
    static let calculatorProblems: Set<Int> = [44, 45, 46]
    static let sketchProblems: Set<Int> = [12, 13, 20, 26, 30, 31, 32, 33, 34, 36, 40]

    private static func letters(_ last: Character) -> [String] {
        "abcdefghijklmnopqrstuvwxyz".prefix { $0 <= last }.map { String($0) }
    }

    private static let roman = ["i", "ii", "iii", "iv"]

    /// Lettered parts per problem, from the review sheet.
    static func parts(for number: Int) -> [String] {
        switch number {
        case 1: letters("k")
        case 2, 6, 7, 8, 16, 26, 27, 51: letters("c")
        case 3, 18, 19, 39: letters("d")
        case 13, 14, 15, 43: letters("e")
        case 4, 11, 12, 22, 25, 28, 29, 35, 36, 40, 41, 42, 48, 49, 52: letters("b")
        case 9: ["domain & range"] + letters("d")
        case 23, 24: ["standard form"] + letters("d")
        case 30, 31, 32, 33, 34: roman
        default: []
        }
    }

    /// Topic areas the mock final draws one item from. Calculator problems are handled separately.
    static let mockTopics: [(name: String, items: [String])] = [
        ("Real solutions", ProblemCatalog.letters("k").map { "1\($0)" }),
        ("Complex solutions", ["2a", "2b", "2c"]),
        ("Inequalities", ["3a", "3b", "3c", "3d"]),
        ("Lines", ["4a", "4b"]),
        ("Linear model", ["5"]),
        ("Function evaluation", ["6a", "6b", "6c", "7a", "7b", "7c"]),
        ("Domain", ["8a", "8b", "8c"]),
        ("Graph reading", ["9", "10", "11a", "11b"]),
        ("Piecewise sketches", ["12a", "12b"]),
        ("Transformations", ["13a", "13b", "13c", "13d", "13e"]),
        ("Function operations", ["14a", "14b", "14c", "14d", "14e", "15a", "15b", "15c", "15d", "15e"]),
        ("Composition", ["16a", "16b", "16c", "17", "18a", "18b", "18c", "18d", "19a", "19b", "19c", "19d"]),
        ("Inverses", ["20", "21", "22a", "22b"]),
        ("Parabolas", ["23", "24", "25a", "25b"]),
        ("Polynomial graphs", ["26a", "26b", "26c"]),
        ("Long division", ["27a", "27b", "27c"]),
        ("Rational zeros", ["28a", "28b", "29a", "29b"]),
        ("Rational functions", ["30", "31", "32", "33", "34"]),
        ("Circles", ["35a", "35b"]),
        ("Exponential graphs", ["36a", "36b"]),
        ("Log basics", ["37", "38", "39a", "39b", "39c", "39d"]),
        ("Log graphs", ["40a", "40b"]),
        ("Log properties", ["41a", "41b", "42a", "42b"]),
        ("Exponential equations", ["43a", "43b", "43c", "43d", "43e"]),
        ("Systems", ["47", "48a", "48b", "49a", "49b"]),
        ("Word problem", ["50"]),
        ("Simplifying", ["51a", "51b", "51c"]),
        ("Completing the square", ["52a", "52b"]),
    ]

    static func topic(for key: String) -> String? {
        let number = ProblemRef(key).number
        if calculatorProblems.contains(number) { return "Calculator" }
        return mockTopics.first { topic in topic.items.contains { ProblemRef($0).number == number } }?.name
    }
}

// MARK: - PDF locations

/// A spot in a PDF: zero-based page index and the distance from the top of the page in points.
struct PDFSpot: Equatable {
    let pageIndex: Int
    let top: Double
}

enum PDFMap {
    static let reviewFile = "final_exam_review"
    static let answersFile = "final_exam_review_answers"

    // Measured from the bundled PDFs (US Letter, 792 pt tall).
    private static let review: [Int: (page: Int, top: Double)] = [
        1: (1, 75), 2: (1, 265), 3: (1, 336), 4: (1, 420), 5: (1, 478), 6: (1, 517), 7: (1, 581), 8: (1, 645),
        9: (2, 62), 10: (2, 242), 11: (2, 410),
        12: (3, 49), 13: (3, 148), 14: (3, 254), 15: (3, 347), 16: (3, 440), 17: (3, 505), 18: (3, 532), 19: (3, 610),
        20: (4, 36), 21: (4, 175), 22: (4, 317), 23: (4, 382), 24: (4, 472), 25: (4, 563), 26: (4, 634),
        27: (5, 36), 28: (5, 101), 29: (5, 153), 30: (5, 208), 31: (5, 291), 32: (5, 373), 33: (5, 457),
        34: (5, 542), 35: (5, 623), 36: (5, 675),
        37: (6, 36), 38: (6, 62), 39: (6, 88), 40: (6, 158), 41: (6, 210), 42: (6, 262), 43: (6, 301),
        44: (6, 392), 45: (6, 431), 46: (6, 469), 47: (6, 514), 48: (6, 546),
        49: (7, 36), 50: (7, 145), 51: (7, 196), 52: (7, 333),
    ]

    // The key is two columns; positions point at each answer's number.
    private static let answers: [Int: (page: Int, top: Double)] = [
        1: (1, 61), 2: (1, 259), 3: (1, 315), 4: (1, 384), 5: (1, 467), 6: (1, 497), 7: (1, 557), 8: (1, 586),
        9: (1, 646), 10: (1, 690), 11: (1, 66), 12: (1, 170), 13: (1, 468),
        14: (2, 392), 15: (2, 499), 16: (2, 611), 17: (2, 671), 18: (2, 38), 19: (2, 112), 20: (2, 157),
        21: (2, 290), 22: (2, 322), 23: (2, 372), 24: (2, 454), 25: (2, 559), 26: (2, 613),
        27: (3, 276), 28: (3, 345), 29: (3, 395), 30: (3, 439), 31: (3, 609), 32: (3, 36), 33: (3, 199),
        34: (3, 377), 35: (3, 556), 36: (3, 609),
        37: (4, 200), 38: (4, 215), 39: (4, 232), 40: (4, 310), 41: (4, 606), 42: (4, 660), 43: (4, 36),
        44: (4, 152), 45: (4, 167), 46: (4, 182), 47: (4, 196), 48: (4, 213), 49: (4, 484), 50: (4, 532),
    ]

    static func reviewSpot(for key: String) -> PDFSpot {
        let number = ProblemRef(key).number
        let entry = review[number] ?? (page: 1, top: 0)
        return PDFSpot(pageIndex: entry.page - 1, top: entry.top)
    }

    /// The answer key has no answers for 51 and 52.
    static func hasAnswer(for key: String) -> Bool { answers[ProblemRef(key).number] != nil }

    static func answerSpot(for key: String) -> PDFSpot {
        let ref = ProblemRef(key)
        // 26b-c continue at the top of key page 3; 36b at the top of key page 4.
        if ref.number == 26, let part = ref.part, part != "a" { return PDFSpot(pageIndex: 2, top: 20) }
        if ref.number == 36, ref.part == "b" { return PDFSpot(pageIndex: 3, top: 20) }
        let entry = answers[ref.number] ?? (page: 4, top: 0)
        return PDFSpot(pageIndex: entry.page - 1, top: entry.top)
    }
}
