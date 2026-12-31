import SwiftUI

/// Credits and licenses of the pictures.
struct AboutView: View {
    @Environment(\.dismiss) private var dismiss

    private var credits: [PaintingCredit] {
        (ImageLibrary.shared.images ?? []).compactMap(PaintingCredit.init)
            .sorted { $0.title.localizedStandardCompare($1.title) == .orderedAscending }
    }

    private var version: String {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "–"
        let build = info?["CFBundleVersion"] as? String ?? "–"
        return "\(version) (\(build))"
    }

    var body: some View {
        let credits = credits
        let licensed = credits.filter { $0.license != nil }
        NavigationStack {
            List {
                Section {
                    LabeledContent("Version", value: version)
                }

                Section("Pictures") {
                    Text("The paintings are in the public domain: their copyright has expired. The pictures of them come from Wikimedia Commons, where museums, Google Arts & Culture and volunteers have shared them.")
                    Text("Except for the photos listed below, the pictures are marked there as public domain or CC0. Thank you to everyone who made them available.")
                    link("Wikimedia Commons", "https://commons.wikimedia.org/")
                    link("Public Domain Mark", "https://creativecommons.org/publicdomain/mark/1.0/")
                    link("CC0 1.0", "https://creativecommons.org/publicdomain/zero/1.0/")
                }

                if !licensed.isEmpty {
                    Section {
                        ForEach(licensed) { licensedPhoto($0) }
                    } header: {
                        Text("Photos under a Creative Commons license")
                    } footer: {
                        Text("Changes: the photos are scaled down and cut into puzzle pieces. These changed versions are shared under the same license. The photographers don't endorse this app.")
                    }
                }

                Section {
                    Text("This app is not affiliated with or endorsed by the Wikimedia Foundation, the museums or any other source of the pictures.")
                }

                if !credits.isEmpty {
                    Section {
                        ForEach(credits) { credit in
                            Link(destination: credit.page) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(credit.title).foregroundStyle(.white)
                                    if let painter = ImageLibrary.shared.labels[credit.id]?.painter {
                                        Text(painter).font(.footnote).foregroundStyle(.secondary)
                                    }
                                }
                            }
                        }
                    } header: {
                        Text("All \(credits.count) pictures")
                    } footer: {
                        Text("Each links to its page on Wikimedia Commons, with the source and license.")
                    }
                }
            }
            .navigationTitle("About")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .tint(.puzzleAccent)
        .preferredColorScheme(.dark)
    }

    private func licensedPhoto(_ credit: PaintingCredit) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Link(credit.title, destination: credit.page)
                .multilineTextAlignment(.leading)
            if let license = credit.license {
                HStack(spacing: 4) {
                    Text("Photo:")
                    Link(license.photographer, destination: license.photographerURL)
                    Text("·")
                    Link(license.name, destination: license.url)
                }
                .font(.footnote)
            }
        }
        // Several links in one row: each needs its own tap area.
        .buttonStyle(.borderless)
    }

    @ViewBuilder
    private func link(_ title: String, _ address: String) -> some View {
        if let url = URL(string: address) { Link(title, destination: url) }
    }
}
