import GameKit
import SwiftUI

struct StartScreenView: View {
    @Binding var filter: PaintingFilter
    var onStart: (GameConfig) -> Void

    /// Stored on the device, like the filters.
    @AppStorage("StartScreenDifficulty") private var difficulty: Difficulty = .normal
    @State private var selectedImage: URL?
    @State private var showsAbout = false
    @State private var showsRewards = false
    private var library: ImageLibrary { .shared }
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    private let store = GameStore.shared

    private var isCompact: Bool { horizontalSizeClass == .compact }

    /// Saved progress for the selected painting at `difficulty`.
    private func summary(for difficulty: Difficulty) -> SavedPuzzle.Summary? {
        guard let selectedImage else { return nil }
        return store.summary(imageURL: selectedImage, difficulty: difficulty)
    }

    var body: some View {
        ZStack {
            BoardBackground()

            GeometryReader { geo in
                RewardPuzzleView(level: difficulty, size: geo.size, cardWidth: cardWidth(for: geo.size))
            }
            .ignoresSafeArea()

            GeometryReader { geo in
                ScrollView {
                    card(width: cardWidth(for: geo.size))
                        .frame(maxWidth: .infinity)
                        .frame(minHeight: geo.size.height)
                }
                .scrollBounceBehavior(.basedOnSize)
            }
        }
        .overlay(alignment: .topTrailing) { cornerButtons }
        .sheet(isPresented: $showsAbout) { AboutView() }
        .sheet(isPresented: $showsRewards) { RewardsView() }
        .onChange(of: showsAbout || showsRewards) { _, isShown in
            // It would float above the sheet.
            GKAccessPoint.shared.isActive = !isShown
        }
        .onAppear {
            // Game Center button (profile, friends); only shown when signed in.
            GKAccessPoint.shared.location = .topLeading
            GKAccessPoint.shared.isActive = true
        }
        .onDisappear {
            GKAccessPoint.shared.isActive = false
        }
    }

    private var cornerButtons: some View {
        HStack(spacing: 10) {
            cornerButton("Rewards", icon: "trophy.fill") { showsRewards = true }
            cornerButton("About", icon: "info") { showsAbout = true }
        }
        .padding(.top, 8)
        .padding(.trailing, 16)
    }

    private func cornerButton(_ title: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 44, height: 44)
                .background(Color.black.opacity(0.65), in: Circle())
                .overlay(Circle().stroke(Color.white.opacity(0.2), lineWidth: 1))
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
    }

    private func cardWidth(for size: CGSize) -> CGFloat {
        let preferred: CGFloat = size.width > size.height ? 760 : 460
        // Leave the outer padding free on narrow screens (iPhone).
        return max(0, min(preferred, size.width - 2 * outerPadding))
    }

    private var outerPadding: CGFloat { isCompact ? 16 : 24 }

    private func card(width: CGFloat) -> some View {
        VStack(spacing: 28) {
            Text("Gogh to Pieces")
                .font(.system(size: 34, weight: .bold))
                .foregroundStyle(.white)

            VStack(alignment: .leading, spacing: 8) {
                sectionLabel("Difficulty")
                difficultyPicker
            }

            VStack(alignment: .leading, spacing: 8) {
                sectionLabel("Choose an image")
                filterBar(isWide: width >= 700)
                carousel
                    .frame(height: isCompact ? 144 : 174)
                    .frame(maxWidth: .infinity)
                    .background(Color.white.opacity(0.07),
                                in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }

            VStack(spacing: 10) {
                if let status = statusText {
                    Text(status)
                        .font(.system(size: 14))
                        .foregroundStyle(.white.opacity(0.7))
                }
                Button {
                    if let selectedImage {
                        onStart(GameConfig(imageURL: selectedImage, difficulty: difficulty))
                    }
                } label: {
                    Text(startTitle).frame(maxWidth: .infinity)
                }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(selectedImage == nil)
                .opacity(selectedImage == nil ? 0.5 : 1)
            }
        }
        .padding(.horizontal, isCompact ? 20 : 40)
        .padding(.vertical, isCompact ? 24 : 36)
        .frame(width: width)
        .background(Color.black.opacity(0.78), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(Color.white.opacity(0.1), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.4), radius: 30, y: 20)
        .padding(outerPadding)
        .task { selectFirstImageIfNeeded() }
        .onChange(of: filteredImages) { selectFirstImageIfNeeded() }
    }

    private var startTitle: String {
        guard let saved = summary(for: difficulty) else { return "Start" }
        return saved.isCompleted ? "View" : "Resume"
    }

    private var statusText: String? {
        guard let saved = summary(for: difficulty) else { return nil }
        if saved.isCompleted {
            let best = saved.bestTime ?? saved.elapsed
            return "Completed in \(formatTime(saved.elapsed))" + (best < saved.elapsed ? " · best \(formatTime(best))" : "")
        }
        return "In progress · \(formatTime(saved.elapsed))"
    }

    /// Available paintings that match the filters.
    private var filteredImages: [URL]? {
        library.availableImages.map { filter.apply(to: $0, labels: library.labels, progress: boardProgress) }
    }

    /// How far the painting's puzzle is at the selected difficulty.
    private func boardProgress(_ url: URL) -> BoardProgress {
        guard let saved = progress(for: url) else { return .notStarted }
        return saved.isCompleted ? .completed : .inProgress
    }

    /// Painter and type menus, hidden until the painting list has categories, and the
    /// board state menu: in one row if the card is wide enough, else in two.
    @ViewBuilder
    private func filterBar(isWide: Bool) -> some View {
        let images = library.availableImages ?? []
        let painters = filter.painterOptions(in: images, labels: library.labels, progress: boardProgress)
        let types = filter.typeOptions(in: images, labels: library.labels, progress: boardProgress)
        let hasCategories = !library.labels.values.allSatisfy { $0.painter == nil && $0.type == nil }
        if isWide {
            HStack(spacing: 8) {
                if hasCategories { categoryMenus(painters: painters, types: types) }
                progressMenu(images)
            }
        } else {
            VStack(spacing: 8) {
                if hasCategories {
                    HStack(spacing: 8) { categoryMenus(painters: painters, types: types) }
                }
                progressMenu(images)
            }
        }
    }

    @ViewBuilder
    private func categoryMenus(painters: [PaintingFilter.Option], types: [PaintingFilter.Option]) -> some View {
        filterMenu("Painter", all: "All painters", selected: filter.painter, selection: $filter.painter) {
            ForEach(painters) { Text("\($0.name) (\($0.count))").tag(String?.some($0.name)) }
        }
        filterMenu("Type", all: "All types", selected: filter.type, selection: $filter.type) {
            ForEach(types) { Text("\($0.name) (\($0.count))").tag(String?.some($0.name)) }
        }
    }

    private func progressMenu(_ images: [URL]) -> some View {
        let counts = filter.progressCounts(in: images, labels: library.labels, progress: boardProgress)
        return filterMenu("Board state", all: "Any state", selected: filter.progress?.title,
                          selection: $filter.progress) {
            ForEach(BoardProgress.allCases) {
                Text("\($0.title) (\(counts[$0] ?? 0))").tag(BoardProgress?.some($0))
            }
        }
    }

    private func filterMenu<Value: Hashable>(
        _ title: String, all: String, selected: String?, selection: Binding<Value?>,
        @ViewBuilder options: () -> some View
    ) -> some View {
        let isActive = selected != nil
        return Menu {
            Picker(title, selection: selection) {
                Text(all).tag(Value?.none)
                options()
            }
        } label: {
            HStack(spacing: 6) {
                Text(selected ?? all)
                    .lineLimit(1)
                Spacer(minLength: 0)
                Image(systemName: "chevron.up.chevron.down")
                    .font(.system(size: 11, weight: .semibold))
                    .opacity(0.6)
            }
            .font(.system(size: 14, weight: isActive ? .bold : .medium))
            .foregroundStyle(.white)
            .padding(.horizontal, 12)
            .frame(maxWidth: .infinity, minHeight: 44)
            .background(isActive ? Color.puzzleAccent : Color.white.opacity(0.07),
                        in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .contentShape(Rectangle())
        }
        .menuOrder(.fixed)
        .accessibilityLabel(title)
        .accessibilityValue(selected ?? all)
    }

    @ViewBuilder
    private var carousel: some View {
        if let images = filteredImages, !images.isEmpty {
            ScrollViewReader { proxy in
                ScrollView(.horizontal, showsIndicators: false) {
                    LazyHStack(spacing: 8) {
                        let ordered = sortedByProgress(images)
                        ForEach(Array(ordered.enumerated()), id: \.element) { index, url in
                            thumbnail(url, index: index, total: ordered.count)
                                .id(url)
                        }
                    }
                    .padding(12)
                }
                .onChange(of: selectedImage) { _, newValue in
                    withAnimation { proxy.scrollTo(newValue, anchor: .center) }
                }
                .onChange(of: filter) {
                    withAnimation { proxy.scrollTo(selectedImage, anchor: .center) }
                }
                .onChange(of: difficulty) {
                    withAnimation { proxy.scrollTo(selectedImage, anchor: .center) }
                }
            }
        } else if filter.isActive, library.availableImages?.isEmpty == false {
            VStack(spacing: 8) {
                Text("No paintings match these filters.")
                    .foregroundStyle(.white.opacity(0.6))
                Button("Clear filters") { filter = PaintingFilter() }
                    .tint(.puzzleAccent)
            }
        } else if library.isOffline {
            VStack(spacing: 8) {
                Text("Couldn't load images.")
                    .foregroundStyle(.white.opacity(0.6))
                Button("Try again") {
                    Task { await library.refresh() }
                }
                .tint(.puzzleAccent)
            }
        } else {
            ProgressView().tint(.white)
        }
    }

    private func thumbnail(_ url: URL, index: Int, total: Int) -> some View {
        let isSelected = url == selectedImage
        return Button {
            selectedImage = url
        } label: {
            CachedThumbnail(url: url, isOffline: library.isOffline)
            .frame(width: isCompact ? 160 : 200, height: isCompact ? 120 : 150)
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(alignment: .topTrailing) {
                if let saved = store.summary(imageURL: url, difficulty: difficulty) {
                    Image(systemName: saved.isCompleted ? "checkmark.circle.fill" : "circle.lefthalf.filled")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(.white, Color.puzzleAccent)
                        .padding(6)
                        .shadow(color: .black.opacity(0.5), radius: 3)
                        .accessibilityHidden(true)
                }
            }
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(isSelected ? Color.puzzleAccent : Color.clear, lineWidth: 3)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(thumbnailLabel(url, index: index, total: total))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func thumbnailLabel(_ url: URL, index: Int, total: Int) -> String {
        let labels = library.labels[url]
        let base = (["Image \(index + 1) of \(total)"] + [labels?.painter, labels?.type].compactMap { $0 })
            .joined(separator: ", ")
        guard let saved = store.summary(imageURL: url, difficulty: difficulty) else { return base }
        return base + (saved.isCompleted ? ", completed" : ", in progress")
    }

    /// Saved progress of `url` at the selected difficulty.
    private func progress(for url: URL) -> SavedPuzzle.Summary? {
        store.summary(imageURL: url, difficulty: difficulty)
    }

    /// In-progress paintings first, then never played, then solved; otherwise in list order.
    private func sortedByProgress(_ images: [URL]) -> [URL] {
        func rank(_ url: URL) -> Int {
            guard let saved = progress(for: url) else { return 1 }
            return saved.isCompleted ? 2 : 0
        }
        return images.enumerated()
            .sorted { (rank($0.element), $0.offset) < (rank($1.element), $1.offset) }
            .map(\.element)
    }

    /// Select the first painting once the list is known, or again if the selected one
    /// went away or is filtered out.
    private func selectFirstImageIfNeeded() {
        guard let images = filteredImages else { return }
        if selectedImage.map(images.contains) != true {
            selectedImage = sortedByProgress(images).first
        }
    }

    private var difficultyPicker: some View {
        HStack(spacing: 4) {
            ForEach(Difficulty.allCases) { d in
                let isSelected = d == difficulty
                Button {
                    difficulty = d
                } label: {
                    VStack(spacing: 2) {
                        Text(d.title)
                            .font(.system(size: 16, weight: isSelected ? .bold : .medium))
                        HStack(spacing: 3) {
                            if let saved = summary(for: d) {
                                Image(systemName: saved.isCompleted ? "checkmark.circle.fill" : "circle.lefthalf.filled")
                                    .accessibilityLabel(saved.isCompleted ? "Completed" : "In progress")
                            }
                            Text("\(d.pieceCount) pcs")
                        }
                        .font(.system(size: 12))
                        .opacity(0.6)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .foregroundStyle(isSelected ? Color.white : Color.white.opacity(0.6))
                    .background(isSelected ? Color.puzzleAccent : Color.clear,
                                in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
        .padding(4)
        .background(Color.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .animation(.easeOut(duration: 0.15), value: difficulty)
    }

    private func sectionLabel(_ text: String) -> some View {
        Text(text.uppercased())
            .font(.system(size: 12))
            .tracking(1)
            .foregroundStyle(.white.opacity(0.6))
    }
}

/// A painting's thumbnail, with a spinner while it downloads.
private struct CachedThumbnail: View {
    let url: URL
    /// Changes when it is worth trying again.
    let isOffline: Bool

    @State private var image: UIImage?
    @State private var failed = false

    var body: some View {
        ZStack {
            if let image {
                Image(uiImage: image).resizable().scaledToFill()
            } else {
                Color.black.opacity(0.3)
                if failed {
                    Image(systemName: "photo").foregroundStyle(.white.opacity(0.5))
                } else {
                    ProgressView().tint(.white)
                }
            }
        }
        .task(id: isOffline) {
            guard image == nil else { return }
            failed = false
            image = await ImageLibrary.shared.thumbnail(for: url)
            failed = image == nil && !Task.isCancelled
        }
    }
}

#Preview {
    StartScreenView(filter: .constant(PaintingFilter())) { _ in }
}
