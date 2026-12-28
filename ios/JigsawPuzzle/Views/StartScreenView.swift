import GameKit
import SwiftUI

struct StartScreenView: View {
    @Binding var filter: PaintingFilter
    var onStart: (GameConfig) -> Void

    @State private var difficulty: Difficulty = .normal
    @State private var selectedImage: URL?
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
                ScrollView {
                    card(width: cardWidth(for: geo.size))
                        .frame(maxWidth: .infinity)
                        .frame(minHeight: geo.size.height)
                }
                .scrollBounceBehavior(.basedOnSize)
            }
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

    private func cardWidth(for size: CGSize) -> CGFloat {
        let preferred: CGFloat = size.width > size.height ? 760 : 460
        // Leave the outer padding free on narrow screens (iPhone).
        return max(0, min(preferred, size.width - 2 * outerPadding))
    }

    private var outerPadding: CGFloat { isCompact ? 16 : 24 }

    private func card(width: CGFloat) -> some View {
        VStack(spacing: 28) {
            Text("Jigsaw Puzzle")
                .font(.system(size: 34, weight: .bold))
                .foregroundStyle(.white)

            VStack(alignment: .leading, spacing: 8) {
                sectionLabel("Difficulty")
                difficultyPicker
            }

            VStack(alignment: .leading, spacing: 8) {
                sectionLabel("Choose an image")
                filterBar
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
        .background(Color.black.opacity(0.55), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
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
        library.availableImages.map { filter.apply(to: $0, labels: library.labels) }
    }

    /// Painter and type menus; hidden until the painting list has categories.
    @ViewBuilder
    private var filterBar: some View {
        let images = library.availableImages ?? []
        let painters = filter.painterOptions(in: images, labels: library.labels)
        let types = filter.typeOptions(in: images, labels: library.labels)
        if !painters.isEmpty || !types.isEmpty {
            HStack(spacing: 8) {
                filterMenu("Painter", all: "All painters", options: painters, selection: $filter.painter)
                filterMenu("Type", all: "All types", options: types, selection: $filter.type)
            }
        }
    }

    private func filterMenu(_ title: String, all: String, options: [PaintingFilter.Option],
                            selection: Binding<String?>) -> some View {
        let isActive = selection.wrappedValue != nil
        return Menu {
            Picker(title, selection: selection) {
                Text(all).tag(String?.none)
                ForEach(options) { option in
                    Text("\(option.name) (\(option.count))").tag(String?.some(option.name))
                }
            }
        } label: {
            HStack(spacing: 6) {
                Text(selection.wrappedValue ?? all)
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
        .accessibilityValue(selection.wrappedValue ?? all)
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
            CachedThumbnail(url: url, isCached: library.cached.contains(url))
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

/// A painting's thumbnail from the local image store, with a spinner while it downloads.
private struct CachedThumbnail: View {
    let url: URL
    let isCached: Bool

    @State private var image: UIImage?

    var body: some View {
        ZStack {
            if let image {
                Image(uiImage: image).resizable().scaledToFill()
            } else {
                Color.black.opacity(0.3)
                if !isCached { ProgressView().tint(.white) }
            }
        }
        .task(id: isCached) {
            guard isCached, image == nil else { return }
            image = await ImageCache.thumbnail(for: url)
        }
    }
}

#Preview {
    StartScreenView(filter: .constant(PaintingFilter())) { _ in }
}
