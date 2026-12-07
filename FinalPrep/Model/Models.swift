import Foundation

enum ProblemStatus: String, Codable, CaseIterable, Identifiable {
    case right, shaky, wrong

    var id: String { rawValue }

    var title: String {
        switch self {
        case .right: "Right"
        case .shaky: "Shaky"
        case .wrong: "Wrong"
        }
    }

    var detail: String {
        switch self {
        case .right: "Correct in under 3 minutes"
        case .shaky: "Correct but slow or unsure"
        case .wrong: "Incorrect"
        }
    }

    var symbol: String {
        switch self {
        case .right: "checkmark"
        case .shaky: "exclamationmark"
        case .wrong: "xmark"
        }
    }

    var isMiss: Bool { self != .right }
}

/// The four phases of a regular study day.
enum StudyPhase: String, Codable, CaseIterable, Identifiable {
    case warmUp, coldAttempt, triage, errorLog

    var id: String { rawValue }

    var title: String {
        switch self {
        case .warmUp: "Warm-up"
        case .coldAttempt: "Cold attempt"
        case .triage: "Triage"
        case .errorLog: "Error log"
        }
    }

    var symbol: String {
        switch self {
        case .warmUp: "flame"
        case .coldAttempt: "pencil.and.scribble"
        case .triage: "checklist"
        case .errorLog: "exclamationmark.bubble"
        }
    }
}

/// The steps of the mock final day.
enum MockStep: String, Codable, CaseIterable, Identifiable {
    case build, exam, triage, errorLog, nightBefore

    var id: String { rawValue }

    var title: String {
        switch self {
        case .build: "Build"
        case .exam: "Mock final"
        case .triage: "Triage"
        case .errorLog: "Error log"
        case .nightBefore: "Night before"
        }
    }

    var symbol: String {
        switch self {
        case .build: "square.stack.3d.up"
        case .exam: "timer"
        case .triage: "checklist"
        case .errorLog: "exclamationmark.bubble"
        case .nightBefore: "moon.stars"
        }
    }
}

/// Where on a day a problem was worked. The same problem can appear in several sections across days.
enum AttemptSection: String, Codable {
    case warmUp, redo, cold, mock

    var title: String {
        switch self {
        case .warmUp: "Warm-up"
        case .redo: "Redo"
        case .cold: "Review"
        case .mock: "Mock"
        }
    }
}

/// One problem worked on one day: its canvas, status and checklist.
struct Attempt: Codable, Identifiable, Equatable {
    var id: String
    var dayID: String
    var section: AttemptSection
    var problem: String
    var status: ProblemStatus?
    var partsDone: [String] = []
    var doneAttempting = false
    var retryWithNewNumbersDone = false
    var hasDrawing = false
    var updatedAt = Date()

    static func makeID(dayID: String, section: AttemptSection, problem: String) -> String {
        "\(dayID)|\(section.rawValue)|\(problem)"
    }

    init(dayID: String, section: AttemptSection, problem: String) {
        self.id = Attempt.makeID(dayID: dayID, section: section, problem: problem)
        self.dayID = dayID
        self.section = section
        self.problem = problem
    }

    /// A reference to an attempt that may not exist yet in the store.
    struct Ref: Hashable, Identifiable {
        let dayID: String
        let section: AttemptSection
        let problem: String
        var id: String { Attempt.makeID(dayID: dayID, section: section, problem: problem) }
    }

    var ref: Ref { Ref(dayID: dayID, section: section, problem: problem) }

    var isWorked: Bool { hasDrawing || status != nil || doneAttempting || !partsDone.isEmpty }
}

struct ErrorLogEntry: Codable, Identifiable, Equatable {
    var id = UUID()
    var dayID: String
    var attemptID: String
    var problem: String
    var whatIDid = ""
    var fixRule = ""
    var hasSketch = false
    var createdAt = Date()
    var updatedAt = Date()

    var isFilled: Bool {
        !whatIDid.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !fixRule.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
}

struct MockState: Codable, Equatable {
    var seed: UInt64 = 1
    var minutes = 100
    /// Frozen item list once the mock starts. Empty while still in the builder.
    var items: [String] = []

    var hasStarted: Bool { !items.isEmpty }
}

struct DayState: Codable, Equatable {
    /// Raw values of completed StudyPhase or MockStep cases.
    var completed: Set<String> = []
    /// Accumulated timer seconds keyed by phase or step raw value.
    var elapsed: [String: Double] = [:]
    var coldMinutes = 60
    var errorLogReviewed = false
    var mock = MockState()
    /// Ticked checklist items (night before, morning of) and other per-day flags.
    var checked: Set<String> = []
}

struct AppSettings: Codable, Equatable {
    var pencilOnly: Bool
    var highlightToday = true

    /// The Simulator has no Apple Pencil, so it defaults to accepting any input.
    static var platformDefault: AppSettings {
        #if targetEnvironment(simulator)
        AppSettings(pencilOnly: false)
        #else
        AppSettings(pencilOnly: true)
        #endif
    }
}

struct AppData: Codable {
    var version = 1
    var attempts: [String: Attempt] = [:]
    var errorLog: [ErrorLogEntry] = []
    var days: [String: DayState] = [:]
    var settings = AppSettings.platformDefault
}
