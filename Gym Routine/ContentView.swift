import SwiftUI
import SwiftData

// MARK: - App Entry

@main
struct IronLogApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(for: [Routine.self, RoutineExercise.self, WorkoutSession.self, CompletedSet.self])
    }
}

// MARK: - Root View

struct ContentView: View {
    var body: some View {
        TabView {
            HomeView()
                .tabItem {
                    Label("Home", systemImage: "house")
                }

            RoutinesView()
                .tabItem {
                    Label("Routines", systemImage: "list.bullet.rectangle")
                }

            HistoryView()
                .tabItem {
                    Label("History", systemImage: "clock.arrow.circlepath")
                }

            ProgressDashboardView()
                .tabItem {
                    Label("Progress", systemImage: "chart.line.uptrend.xyaxis")
                }
        }
    }
}

// MARK: - Models

@Model
final class Routine {
    var id: UUID
    var name: String
    var createdAt: Date
    @Relationship(deleteRule: .cascade) var exercises: [RoutineExercise]

    init(
        id: UUID = UUID(),
        name: String,
        createdAt: Date = .now,
        exercises: [RoutineExercise] = []
    ) {
        self.id = id
        self.name = name
        self.createdAt = createdAt
        self.exercises = exercises
    }
}

@Model
final class RoutineExercise {
    var id: UUID
    var name: String
    var targetSets: Int
    var targetReps: Int
    var restSeconds: Int
    var order: Int
    var notes: String

    init(
        id: UUID = UUID(),
        name: String,
        targetSets: Int = 3,
        targetReps: Int = 10,
        restSeconds: Int = 90,
        order: Int = 0,
        notes: String = ""
    ) {
        self.id = id
        self.name = name
        self.targetSets = targetSets
        self.targetReps = targetReps
        self.restSeconds = restSeconds
        self.order = order
        self.notes = notes
    }
}

@Model
final class WorkoutSession {
    var id: UUID
    var routineName: String
    var date: Date
    var durationMinutes: Int
    var totalVolume: Double
    @Relationship(deleteRule: .cascade) var completedSets: [CompletedSet]

    init(
        id: UUID = UUID(),
        routineName: String,
        date: Date = .now,
        durationMinutes: Int = 0,
        totalVolume: Double = 0,
        completedSets: [CompletedSet] = []
    ) {
        self.id = id
        self.routineName = routineName
        self.date = date
        self.durationMinutes = durationMinutes
        self.totalVolume = totalVolume
        self.completedSets = completedSets
    }
}

@Model
final class CompletedSet {
    var id: UUID
    var exerciseName: String
    var reps: Int
    var weight: Double
    var isWarmup: Bool

    init(
        id: UUID = UUID(),
        exerciseName: String,
        reps: Int,
        weight: Double,
        isWarmup: Bool = false
    ) {
        self.id = id
        self.exerciseName = exerciseName
        self.reps = reps
        self.weight = weight
        self.isWarmup = isWarmup
    }
}

// MARK: - Shared Styling

struct SurfaceCard<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        content
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Color.gray.opacity(0.10))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(Color.primary.opacity(0.06), lineWidth: 1)
            )
    }
}

struct SummaryCard: View {
    let title: String
    let value: String
    let icon: String

    var body: some View {
        SurfaceCard {
            HStack(spacing: 16) {
                Image(systemName: icon)
                    .font(.title2)
                    .frame(width: 44, height: 44)
                    .background(Color.accentColor.opacity(0.15))
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Text(value)
                        .font(.title2.bold())
                }

                Spacer()
            }
        }
    }
}

struct EmptyStateView: View {
    let title: String
    let message: String

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "dumbbell")
                .font(.system(size: 36))
                .foregroundStyle(.secondary)
            Text(title)
                .font(.headline)
            Text(message)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
    }
}

// MARK: - Home

struct HomeView: View {
    @Query(sort: \Routine.createdAt, order: .reverse) private var routines: [Routine]
    @Query(sort: \WorkoutSession.date, order: .reverse) private var sessions: [WorkoutSession]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    SummaryCard(
                        title: "Total Routines",
                        value: String(routines.count),
                        icon: "figure.strengthtraining.traditional"
                    )

                    SummaryCard(
                        title: "Workouts Logged",
                        value: String(sessions.count),
                        icon: "checkmark.circle"
                    )

                    if let latest = sessions.first {
                        SurfaceCard {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Last Workout")
                                    .font(.headline)
                                Text(latest.routineName)
                                    .font(.title3.bold())
                                Text(latest.date.formatted(date: .abbreviated, time: .shortened))
                                    .foregroundStyle(.secondary)
                                Text("Volume: \(Int(latest.totalVolume)) kg")
                                    .font(.subheadline)
                            }
                        }
                    } else {
                        SurfaceCard {
                            EmptyStateView(
                                title: "No workouts yet",
                                message: "Create a routine and log your first session."
                            )
                        }
                    }
                }
                .padding()
            }
            .navigationTitle("IronLog")
        }
    }
}

// MARK: - Routines

struct RoutinesView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Routine.createdAt, order: .reverse) private var routines: [Routine]
    @State private var showingCreateRoutine = false

    var body: some View {
        NavigationStack {
            Group {
                if routines.isEmpty {
                    EmptyStateView(
                        title: "No routines created",
                        message: "Tap the plus button to build your first routine."
                    )
                } else {
                    List {
                        ForEach(routines) { routine in
                            NavigationLink {
                                RoutineDetailView(routine: routine)
                            } label: {
                                VStack(alignment: .leading, spacing: 6) {
                                    Text(routine.name)
                                        .font(.headline)
                                    Text("\(routine.exercises.count) exercises")
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                }
                                .padding(.vertical, 4)
                            }
                        }
                        .onDelete(perform: deleteRoutine)
                    }
                }
            }
            .navigationTitle("Routines")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        showingCreateRoutine = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showingCreateRoutine) {
                CreateRoutineView()
            }
        }
    }

    private func deleteRoutine(at offsets: IndexSet) {
        for index in offsets {
            modelContext.delete(routines[index])
        }
    }
}

struct CreateRoutineView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @State private var routineName = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Routine Info") {
                    TextField("Example: Push Day", text: $routineName)
                }
            }
            .navigationTitle("New Routine")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        let trimmedName = routineName.trimmingCharacters(in: .whitespacesAndNewlines)
                        let routine = Routine(name: trimmedName)
                        modelContext.insert(routine)
                        dismiss()
                    }
                    .disabled(routineName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }
}

struct RoutineDetailView: View {
    @Bindable var routine: Routine
    @Environment(\.modelContext) private var modelContext
    @State private var showingAddExercise = false
    @State private var showingWorkout = false

    private var sortedExercises: [RoutineExercise] {
        routine.exercises.sorted { $0.order < $1.order }
    }

    var body: some View {
        List {
            if sortedExercises.isEmpty {
                EmptyStateView(
                    title: "No exercises yet",
                    message: "Add your first exercise to this routine."
                )
            } else {
                Section("Exercises") {
                    ForEach(sortedExercises) { exercise in
                        VStack(alignment: .leading, spacing: 6) {
                            Text(exercise.name)
                                .font(.headline)
                            Text("\(exercise.targetSets) sets • \(exercise.targetReps) reps • Rest \(exercise.restSeconds)s")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 4)
                    }
                    .onDelete(perform: deleteExercise)
                }
            }
        }
        .navigationTitle(routine.name)
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                Button("Start") {
                    showingWorkout = true
                }
                .disabled(sortedExercises.isEmpty)

                Button {
                    showingAddExercise = true
                } label: {
                    Image(systemName: "plus")
                }
            }
        }
        .sheet(isPresented: $showingAddExercise) {
            AddExerciseView(routine: routine)
        }
        .sheet(isPresented: $showingWorkout) {
            WorkoutSessionView(routine: routine)
        }
    }

    private func deleteExercise(at offsets: IndexSet) {
        let items = sortedExercises
        for index in offsets {
            let exercise = items[index]
            if let realIndex = routine.exercises.firstIndex(where: { $0.id == exercise.id }) {
                let removed = routine.exercises.remove(at: realIndex)
                modelContext.delete(removed)
            }
        }
    }
}

struct AddExerciseView: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var routine: Routine

    @State private var name = ""
    @State private var sets = 3
    @State private var reps = 10
    @State private var restSeconds = 90
    @State private var notes = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Exercise") {
                    TextField("Exercise name", text: $name)
                    Stepper("Sets: \(sets)", value: $sets, in: 1...10)
                    Stepper("Reps: \(reps)", value: $reps, in: 1...30)
                    Stepper("Rest: \(restSeconds) sec", value: $restSeconds, in: 15...300, step: 15)
                    TextField("Notes", text: $notes, axis: .vertical)
                }
            }
            .navigationTitle("Add Exercise")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        let exercise = RoutineExercise(
                            name: name.trimmingCharacters(in: .whitespacesAndNewlines),
                            targetSets: sets,
                            targetReps: reps,
                            restSeconds: restSeconds,
                            order: routine.exercises.count,
                            notes: notes
                        )
                        routine.exercises.append(exercise)
                        dismiss()
                    }
                    .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }
}

// MARK: - Workout Session

struct WorkoutSessionView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    let routine: Routine

    @State private var setEntries: [SetEntry] = []
    @State private var workoutStartDate = Date()

    var body: some View {
        NavigationStack {
            List {
                ForEach(routine.exercises.sorted(by: { $0.order < $1.order })) { exercise in
                    Section(exercise.name) {
                        ForEach(0..<exercise.targetSets, id: \.self) { setIndex in
                            SetRowView(
                                setNumber: setIndex + 1,
                                entry: binding(for: exercise.name, setNumber: setIndex + 1)
                            )
                        }
                    }
                }
            }
            .navigationTitle("Workout")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Finish") {
                        saveWorkout()
                    }
                }
            }
            .onAppear {
                if setEntries.isEmpty {
                    workoutStartDate = Date()
                    setEntries = routine.exercises.flatMap { exercise in
                        (1...exercise.targetSets).map { setNumber in
                            SetEntry(exerciseName: exercise.name, setNumber: setNumber)
                        }
                    }
                }
            }
        }
    }

    private func binding(for exerciseName: String, setNumber: Int) -> Binding<SetEntry> {
        guard let index = setEntries.firstIndex(where: {
            $0.exerciseName == exerciseName && $0.setNumber == setNumber
        }) else {
            fatalError("Set entry not found")
        }

        return $setEntries[index]
    }

    private func saveWorkout() {
        let completedSets = setEntries
            .filter { $0.reps > 0 || $0.weight > 0 }
            .map {
                CompletedSet(
                    exerciseName: $0.exerciseName,
                    reps: $0.reps,
                    weight: $0.weight,
                    isWarmup: false
                )
            }

        let totalVolume = completedSets.reduce(0.0) { partialResult, set in
            partialResult + (Double(set.reps) * set.weight)
        }

        let duration = max(Int(Date().timeIntervalSince(workoutStartDate) / 60), 1)

        let session = WorkoutSession(
            routineName: routine.name,
            date: .now,
            durationMinutes: duration,
            totalVolume: totalVolume,
            completedSets: completedSets
        )

        modelContext.insert(session)
        dismiss()
    }
}

struct SetEntry: Identifiable, Hashable {
    let id = UUID()
    let exerciseName: String
    let setNumber: Int
    var reps: Int = 0
    var weight: Double = 0
}

struct SetRowView: View {
    let setNumber: Int
    @Binding var entry: SetEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Set \(setNumber)")
                .font(.subheadline.bold())

            HStack {
                VStack(alignment: .leading) {
                    Text("Reps")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    TextField("0", value: $entry.reps, format: .number)
                        .textFieldStyle(.roundedBorder)
                }

                VStack(alignment: .leading) {
                    Text("Weight")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    TextField("0", value: $entry.weight, format: .number)
                        .textFieldStyle(.roundedBorder)
                }
            }
        }
        .padding(.vertical, 4)
    }
}

// MARK: - History

struct HistoryView: View {
    @Query(sort: \WorkoutSession.date, order: .reverse) private var sessions: [WorkoutSession]

    var body: some View {
        NavigationStack {
            Group {
                if sessions.isEmpty {
                    EmptyStateView(
                        title: "No workout history",
                        message: "Completed workouts will appear here."
                    )
                } else {
                    List(sessions) { session in
                        NavigationLink {
                            WorkoutDetailView(session: session)
                        } label: {
                            VStack(alignment: .leading, spacing: 6) {
                                Text(session.routineName)
                                    .font(.headline)
                                Text(session.date.formatted(date: .abbreviated, time: .shortened))
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                Text("Volume: \(Int(session.totalVolume)) kg • \(session.durationMinutes) min")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            .padding(.vertical, 4)
                        }
                    }
                }
            }
            .navigationTitle("History")
        }
    }
}

struct WorkoutDetailView: View {
    let session: WorkoutSession

    private var groupedSets: [String: [CompletedSet]] {
        Dictionary(grouping: session.completedSets, by: { $0.exerciseName })
    }

    var body: some View {
        List {
            Section("Summary") {
                LabeledContent("Routine", value: session.routineName)
                LabeledContent("Date", value: session.date.formatted(date: .abbreviated, time: .shortened))
                LabeledContent("Duration", value: "\(session.durationMinutes) min")
                LabeledContent("Volume", value: "\(Int(session.totalVolume)) kg")
            }

            ForEach(groupedSets.keys.sorted(), id: \.self) { exerciseName in
                Section(exerciseName) {
                    ForEach(Array(groupedSets[exerciseName, default: []].enumerated()), id: \.element.id) { index, set in
                        HStack {
                            Text("Set \(index + 1)")
                            Spacer()
                            Text("\(set.reps) reps × \(set.weight.formatted(.number.precision(.fractionLength(1)))) kg")
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
        .navigationTitle("Workout Detail")
    }
}

// MARK: - Progress

struct ProgressDashboardView: View {
    @Query(sort: \WorkoutSession.date, order: .reverse) private var sessions: [WorkoutSession]

    private var totalVolume: Double {
        sessions.reduce(0.0) { partialResult, session in
            partialResult + session.totalVolume
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    SummaryCard(
                        title: "Total Volume",
                        value: "\(Int(totalVolume)) kg",
                        icon: "scalemass"
                    )

                    SummaryCard(
                        title: "Completed Sessions",
                        value: String(sessions.count),
                        icon: "calendar"
                    )

                    if let best = sessions.max(by: { $0.totalVolume < $1.totalVolume }) {
                        SurfaceCard {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Best Session")
                                    .font(.headline)
                                Text(best.routineName)
                                    .font(.title3.bold())
                                Text("\(Int(best.totalVolume)) kg total volume")
                                Text(best.date.formatted(date: .abbreviated, time: .omitted))
                                    .foregroundStyle(.secondary)
                            }
                        }
                    } else {
                        SurfaceCard {
                            EmptyStateView(
                                title: "No progress data yet",
                                message: "Complete a workout to start tracking performance."
                            )
                        }
                    }
                }
                .padding()
            }
            .navigationTitle("Progress")
        }
    }
}

#Preview {
    ContentView()
        .modelContainer(for: [Routine.self, RoutineExercise.self, WorkoutSession.self, CompletedSet.self], inMemory: true)
}

