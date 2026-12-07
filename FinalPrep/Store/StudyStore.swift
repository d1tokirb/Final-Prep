import Foundation
import Observation
import PencilKit

/// A phase or step timer that is currently running. Not persisted: it is folded into `elapsed` on pause and backgrounding.
struct ActiveTimer: Equatable {
    let dayID: String
    let key: String
    let startedAt: Date
}

@MainActor
@Observable
final class StudyStore {
    private(set) var data = AppData()
    private(set) var activeTimer: ActiveTimer?
    /// Changes on reset so views holding canvases rebuild from scratch.
    private(set) var resetToken = UUID()
    /// Set when saved state could not be read; the bad file is kept next to the new one.
    private(set) var loadWarning: String?

    @ObservationIgnored private var saveTask: Task<Void, Never>?
    private let fileManager = FileManager.default
    private let documents: URL
    private var stateURL: URL { documents.appendingPathComponent("state.json") }
    private var drawingsURL: URL { documents.appendingPathComponent("drawings", isDirectory: true) }

    init(documents: URL? = nil) {
        self.documents = documents
            ?? FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        load()
    }

    // MARK: - Persistence

    private static let encoder: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return encoder
    }()

    private static let decoder: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }()

    private func load() {
        try? fileManager.createDirectory(at: drawingsURL, withIntermediateDirectories: true)
        guard let raw = try? Data(contentsOf: stateURL) else { return }
        do {
            data = try Self.decoder.decode(AppData.self, from: raw)
        } catch {
            let backup = documents.appendingPathComponent("state-unreadable-\(Int(Date().timeIntervalSince1970)).json")
            try? fileManager.moveItem(at: stateURL, to: backup)
            loadWarning = "Saved progress could not be read, so the app started fresh. The old file was kept as \(backup.lastPathComponent)."
        }
    }

    /// Debounced save after any change.
    private func scheduleSave() {
        saveTask?.cancel()
        saveTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(500))
            guard !Task.isCancelled else { return }
            self?.saveNow()
        }
    }

    func saveNow() {
        saveTask?.cancel()
        saveTask = nil
        do {
            let raw = try Self.encoder.encode(data)
            try raw.write(to: stateURL, options: .atomic)
        } catch {
            print("Final Prep: save failed: \(error)")
        }
    }

    /// Called when the app leaves the foreground.
    func prepareForBackground() {
        pauseTimer()
        saveNow()
    }

    func dismissLoadWarning() { loadWarning = nil }

    // MARK: - Settings

    var pencilOnly: Bool {
        get { data.settings.pencilOnly }
        set {
            data.settings.pencilOnly = newValue
            scheduleSave()
        }
    }

    var highlightToday: Bool {
        get { data.settings.highlightToday }
        set {
            data.settings.highlightToday = newValue
            scheduleSave()
        }
    }

    func resetAllProgress() {
        activeTimer = nil
        let settings = data.settings
        data = AppData()
        data.settings = settings
        try? fileManager.removeItem(at: drawingsURL)
        try? fileManager.createDirectory(at: drawingsURL, withIntermediateDirectories: true)
        saveNow()
        resetToken = UUID()
    }

    // MARK: - Days

    var todayID: String { Schedule.dayID(for: Date()) }

    func dayState(_ dayID: String) -> DayState { data.days[dayID] ?? DayState() }

    func updateDay(_ dayID: String, _ change: (inout DayState) -> Void) {
        var state = dayState(dayID)
        change(&state)
        guard state != data.days[dayID] else { return }
        data.days[dayID] = state
        scheduleSave()
    }

    func isComplete(_ key: String, on dayID: String) -> Bool { dayState(dayID).completed.contains(key) }

    func setComplete(_ key: String, on dayID: String, _ done: Bool) {
        updateDay(dayID) { state in
            if done { state.completed.insert(key) } else { state.completed.remove(key) }
        }
        if done, activeTimer?.dayID == dayID, activeTimer?.key == key { pauseTimer() }
    }

    func isChecked(_ id: String, on dayID: String) -> Bool { dayState(dayID).checked.contains(id) }

    func toggleChecked(_ id: String, on dayID: String) {
        updateDay(dayID) { state in
            if state.checked.contains(id) { state.checked.remove(id) } else { state.checked.insert(id) }
        }
    }

    /// Fraction of the day's steps that are done.
    func progress(for day: StudyDay) -> Double {
        let state = dayState(day.id)
        switch day.kind {
        case .study:
            return Double(StudyPhase.allCases.filter { state.completed.contains($0.rawValue) }.count)
                / Double(StudyPhase.allCases.count)
        case .mock:
            return Double(MockStep.allCases.filter { state.completed.contains($0.rawValue) }.count)
                / Double(MockStep.allCases.count)
        case .exam:
            let items = Reference.morningOf
            return Double(items.filter { state.checked.contains($0.id) }.count) / Double(items.count)
        }
    }

    var overallProgress: Double {
        let days = Schedule.studyDays
        return days.map { progress(for: $0) }.reduce(0, +) / Double(days.count)
    }

    // MARK: - Timers

    func elapsed(dayID: String, key: String, at now: Date = Date()) -> Double {
        var total = dayState(dayID).elapsed[key] ?? 0
        if let active = activeTimer, active.dayID == dayID, active.key == key {
            total += max(0, now.timeIntervalSince(active.startedAt))
        }
        return total
    }

    func isRunning(dayID: String, key: String) -> Bool {
        activeTimer?.dayID == dayID && activeTimer?.key == key
    }

    func startTimer(dayID: String, key: String) {
        guard !isRunning(dayID: dayID, key: key) else { return }
        pauseTimer()
        activeTimer = ActiveTimer(dayID: dayID, key: key, startedAt: Date())
    }

    func pauseTimer() {
        guard let active = activeTimer else { return }
        let total = elapsed(dayID: active.dayID, key: active.key)
        activeTimer = nil
        updateDay(active.dayID) { $0.elapsed[active.key] = total }
    }

    /// Ends the countdown by using up the remaining time.
    func skipTimer(dayID: String, key: String, duration: Double) {
        if isRunning(dayID: dayID, key: key) { activeTimer = nil }
        updateDay(dayID) { $0.elapsed[key] = max($0.elapsed[key] ?? 0, duration) }
    }

    func resetTimer(dayID: String, key: String) {
        if isRunning(dayID: dayID, key: key) { activeTimer = nil }
        updateDay(dayID) { $0.elapsed[key] = 0 }
    }

    // MARK: - Attempts

    func attempt(_ ref: Attempt.Ref) -> Attempt {
        data.attempts[ref.id] ?? Attempt(dayID: ref.dayID, section: ref.section, problem: ref.problem)
    }

    func updateAttempt(_ ref: Attempt.Ref, _ change: (inout Attempt) -> Void) {
        var value = attempt(ref)
        change(&value)
        value.updatedAt = Date()
        data.attempts[ref.id] = value
        scheduleSave()
    }

    func setStatus(_ status: ProblemStatus?, for ref: Attempt.Ref) {
        updateAttempt(ref) { $0.status = status }
    }

    func togglePart(_ part: String, for ref: Attempt.Ref) {
        updateAttempt(ref) { attempt in
            if let index = attempt.partsDone.firstIndex(of: part) {
                attempt.partsDone.remove(at: index)
            } else {
                attempt.partsDone.append(part)
            }
        }
    }

    /// Every item on a day, in the order the day presents them.
    func items(for day: StudyDay) -> [Attempt.Ref] {
        switch day.kind {
        case .study:
            let warm = day.warmUp.map { Attempt.Ref(dayID: day.id, section: .warmUp, problem: $0) }
            let redo = redoQueue(for: day).map { Attempt.Ref(dayID: day.id, section: .redo, problem: $0) }
            let cold = day.review.map { Attempt.Ref(dayID: day.id, section: .cold, problem: $0) }
            return warm + redo + cold
        case .mock:
            return dayState(day.id).mock.items.map { Attempt.Ref(dayID: day.id, section: .mock, problem: $0) }
        case .exam:
            return []
        }
    }

    func statusCounts(for refs: [Attempt.Ref]) -> [ProblemStatus: Int] {
        var counts: [ProblemStatus: Int] = [.right: 0, .shaky: 0, .wrong: 0]
        for ref in refs {
            if let status = data.attempts[ref.id]?.status { counts[status, default: 0] += 1 }
        }
        return counts
    }

    var allStatusCounts: [ProblemStatus: Int] {
        var counts: [ProblemStatus: Int] = [.right: 0, .shaky: 0, .wrong: 0]
        for attempt in data.attempts.values {
            if let status = attempt.status { counts[status, default: 0] += 1 }
        }
        return counts
    }

    // MARK: - Redo queue and outstanding misses

    static func naturalOrder(_ lhs: String, _ rhs: String) -> Bool {
        let a = ProblemRef(lhs), b = ProblemRef(rhs)
        if a.number != b.number { return a.number < b.number }
        return (a.part ?? "") < (b.part ?? "")
    }

    /// The most recent status for each problem key, using only marks made before `dayIndex`.
    func latestStatuses(beforeDayIndex dayIndex: Int) -> [String: ProblemStatus] {
        let marked = data.attempts.values
            .filter { $0.status != nil && Schedule.index(of: $0.dayID) < dayIndex }
            .sorted { lhs, rhs in
                let li = Schedule.index(of: lhs.dayID), ri = Schedule.index(of: rhs.dayID)
                return li != ri ? li < ri : lhs.updatedAt < rhs.updatedAt
            }
        var latest: [String: ProblemStatus] = [:]
        for attempt in marked { latest[attempt.problem] = attempt.status }
        return latest
    }

    /// Problems whose latest mark before `dayIndex` is Wrong or Shaky.
    func outstandingMisses(beforeDayIndex dayIndex: Int) -> [String] {
        latestStatuses(beforeDayIndex: dayIndex)
            .filter { $0.value.isMiss }
            .map(\.key)
            .sorted(by: Self.naturalOrder)
    }

    /// Wrong or Shaky problems from earlier days that the schedule says to redo on `day`.
    func redoQueue(for day: StudyDay) -> [String] {
        let dayIndex = Schedule.index(of: day.id)
        let sourceDays = Set(day.redo.fromDays)
        var keys = Set<String>()
        for attempt in data.attempts.values where sourceDays.contains(attempt.dayID)
            && Schedule.index(of: attempt.dayID) < dayIndex
            && attempt.status?.isMiss == true {
            keys.insert(attempt.problem)
        }
        if day.redo.includeOutstanding {
            keys.formUnion(outstandingMisses(beforeDayIndex: dayIndex))
        }
        keys.subtract(day.warmUp)
        keys.subtract(day.review)
        return keys.sorted(by: Self.naturalOrder)
    }

    // MARK: - Mock final

    struct TopicPick: Identifiable {
        let topic: String
        let key: String
        var id: String { key }
    }

    struct MockPlan {
        var topicPicks: [TopicPick]
        var stillMissed: [String]
        var calculator: [String]

        var allItems: [String] { topicPicks.map(\.key) + stillMissed + calculator }
    }

    func mockPlan(seed: UInt64) -> MockPlan {
        var rng = SeededGenerator(seed: seed)
        var picks: [TopicPick] = []
        for topic in ProblemCatalog.mockTopics {
            if let key = topic.items.randomElement(using: &rng) { picks.append(TopicPick(topic: topic.name, key: key)) }
        }
        let chosen = Set(picks.map(\.key))
        let missed = outstandingMisses(beforeDayIndex: Schedule.index(of: Schedule.mockDayID))
            .filter { !chosen.contains($0) && !ProblemRef($0).isCalculator }
        let calculator = ProblemCatalog.calculatorProblems.sorted().map { String($0) }
        return MockPlan(topicPicks: picks, stillMissed: missed, calculator: calculator)
    }

    func reshuffleMock() {
        updateDay(Schedule.mockDayID) { $0.mock.seed = UInt64.random(in: 1...UInt64.max) }
    }

    func setMockMinutes(_ minutes: Int) {
        updateDay(Schedule.mockDayID) { $0.mock.minutes = minutes }
    }

    func startMock() {
        let plan = mockPlan(seed: dayState(Schedule.mockDayID).mock.seed)
        updateDay(Schedule.mockDayID) { state in
            state.mock.items = plan.allItems
            state.completed.insert(MockStep.build.rawValue)
        }
        startTimer(dayID: Schedule.mockDayID, key: MockStep.exam.rawValue)
    }

    /// Back to the builder. Work already done on mock items is kept.
    func rebuildMock() {
        resetTimer(dayID: Schedule.mockDayID, key: MockStep.exam.rawValue)
        updateDay(Schedule.mockDayID) { state in
            state.mock.items = []
            state.completed.remove(MockStep.build.rawValue)
        }
    }

    // MARK: - Error log

    var errorLog: [ErrorLogEntry] {
        data.errorLog.sorted { lhs, rhs in
            let li = Schedule.index(of: lhs.dayID), ri = Schedule.index(of: rhs.dayID)
            return li != ri ? li > ri : lhs.createdAt > rhs.createdAt
        }
    }

    func errorEntries(for dayID: String) -> [ErrorLogEntry] {
        data.errorLog.filter { $0.dayID == dayID }.sorted { $0.createdAt < $1.createdAt }
    }

    func errorEntry(forAttempt attemptID: String) -> ErrorLogEntry? {
        data.errorLog.first { $0.attemptID == attemptID }
    }

    func saveErrorEntry(_ entry: ErrorLogEntry) {
        var entry = entry
        entry.updatedAt = Date()
        if let index = data.errorLog.firstIndex(where: { $0.id == entry.id }) {
            data.errorLog[index] = entry
        } else {
            data.errorLog.append(entry)
        }
        scheduleSave()
    }

    func deleteErrorEntry(_ entry: ErrorLogEntry) {
        data.errorLog.removeAll { $0.id == entry.id }
        try? fileManager.removeItem(at: drawingURL(for: Self.sketchKey(entry.id)))
        scheduleSave()
    }

    /// Entries written on days before `dayID`: the ones to reread at the start of a session.
    func earlierErrorEntries(before dayID: String) -> [ErrorLogEntry] {
        let index = Schedule.index(of: dayID)
        return data.errorLog.filter { Schedule.index(of: $0.dayID) < index }
    }

    // MARK: - Drawings

    static func sketchKey(_ id: UUID) -> String { "error-\(id.uuidString)" }

    private func drawingURL(for key: String) -> URL {
        let safe = key.replacingOccurrences(of: "|", with: "_").replacingOccurrences(of: "/", with: "-")
        return drawingsURL.appendingPathComponent(safe + ".drawing")
    }

    func drawing(for key: String) -> PKDrawing {
        guard let raw = try? Data(contentsOf: drawingURL(for: key)),
              let drawing = try? PKDrawing(data: raw) else { return PKDrawing() }
        return drawing
    }

    /// Saves canvas ink for an attempt.
    func saveDrawing(_ drawing: PKDrawing, for ref: Attempt.Ref) {
        writeDrawing(drawing, key: ref.id)
        let hasInk = !drawing.strokes.isEmpty
        if attempt(ref).hasDrawing != hasInk || data.attempts[ref.id] == nil {
            updateAttempt(ref) { $0.hasDrawing = hasInk }
        }
    }

    /// Saves the optional sketch of an error-log entry.
    func saveSketch(_ drawing: PKDrawing, for entryID: UUID) {
        writeDrawing(drawing, key: Self.sketchKey(entryID))
        if let index = data.errorLog.firstIndex(where: { $0.id == entryID }) {
            let hasInk = !drawing.strokes.isEmpty
            if data.errorLog[index].hasSketch != hasInk {
                data.errorLog[index].hasSketch = hasInk
                scheduleSave()
            }
        }
    }

    private func writeDrawing(_ drawing: PKDrawing, key: String) {
        let url = drawingURL(for: key)
        if drawing.strokes.isEmpty {
            try? fileManager.removeItem(at: url)
        } else {
            do {
                try drawing.dataRepresentation().write(to: url, options: .atomic)
            } catch {
                print("Final Prep: drawing save failed: \(error)")
            }
        }
    }
}

/// Deterministic generator so a mock plan stays the same until reshuffled.
struct SeededGenerator: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) { state = seed == 0 ? 0x9E3779B97F4A7C15 : seed }

    mutating func next() -> UInt64 {
        state &+= 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }
}
