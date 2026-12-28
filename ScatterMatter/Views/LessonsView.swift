import SwiftUI

struct LessonsView: View {
    enum SectionChoice: String, CaseIterable, Identifiable {
        case physics = "Physics"
        case discover = "Discover"
        var id: String { rawValue }
    }

    @State private var section: SectionChoice = .physics
    @State private var selectedLesson: PhysicsLesson? = nil
    @State private var selectedArticle: DiscoverArticle? = nil

    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                Picker("Section", selection: $section) {
                    ForEach(SectionChoice.allCases) { item in
                        Text(item.rawValue).tag(item)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 14)
                .padding(.top, 6)

                ScrollView {
                    LazyVStack(spacing: 12) {
                        if section == .physics {
                            ForEach(ScatterLevels.lessons) { lesson in
                                Button {
                                    selectedLesson = lesson
                                } label: {
                                    LessonCardView(lesson: lesson)
                                }
                                .buttonStyle(.plain)
                            }
                        } else {
                            ForEach(ScatterLevels.discover) { article in
                                Button {
                                    selectedArticle = article
                                } label: {
                                    DiscoverCardView(article: article)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .padding(.horizontal, 14)
                    .padding(.bottom, 20)
                }
            }
            .background(Color(red: 0.024, green: 0.055, blue: 0.082).ignoresSafeArea())
            .navigationTitle("Learn Radiography")
            .sheet(item: $selectedLesson) { lesson in
                LessonDetailSheet(lesson: lesson)
            }
            .sheet(item: $selectedArticle) { article in
                ArticleDetailSheet(article: article)
            }
        }
    }
}

private struct LessonCardView: View {
    let lesson: PhysicsLesson

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text(lesson.icon)
                .font(.headline.weight(.bold))
                .foregroundStyle(.black)
                .frame(width: 44, height: 44)
                .background(
                    LinearGradient(
                        colors: [Color.cyan, Color(red: 0.345, green: 0.941, blue: 0.627)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                )

            VStack(alignment: .leading, spacing: 4) {
                Text(lesson.title)
                    .font(.headline)
                    .foregroundStyle(.white)
                Text(lesson.body)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(3)
            }

            Spacer(minLength: 0)

            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .padding(.top, 4)
        }
        .padding(14)
        .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

private struct DiscoverCardView: View {
    let article: DiscoverArticle

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "waveform.path.ecg.rectangle.fill")
                .font(.title2)
                .foregroundStyle(.cyan)
                .frame(width: 36, height: 36)

            VStack(alignment: .leading, spacing: 4) {
                Text(article.title)
                    .font(.headline)
                    .foregroundStyle(.white)
                Text(article.body)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(3)
            }

            Spacer(minLength: 0)

            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .padding(.top, 4)
        }
        .padding(14)
        .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

private struct LessonDetailSheet: View {
    let lesson: PhysicsLesson
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    HStack(spacing: 12) {
                        Text(lesson.icon)
                            .font(.title2.weight(.bold))
                            .foregroundStyle(.black)
                            .frame(width: 54, height: 54)
                            .background(Color.cyan, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        Text(lesson.title)
                            .font(.title2.weight(.bold))
                    }

                    Text(lesson.body)
                        .font(.body)
                        .foregroundStyle(.primary)

                    VStack(alignment: .leading, spacing: 6) {
                        Label("In the game", systemImage: "gamecontroller.fill")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(.cyan)
                        Text(lesson.inGame)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.cyan.opacity(0.10), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .padding(20)
            }
            .navigationTitle("Physics Lesson")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}

private struct ArticleDetailSheet: View {
    let article: DiscoverArticle
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text(article.title)
                        .font(.title2.weight(.bold))
                    Text(article.body)
                        .font(.body)
                        .foregroundStyle(.primary)
                }
                .padding(20)
            }
            .navigationTitle("Discover Radiography")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
