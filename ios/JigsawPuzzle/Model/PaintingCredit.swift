import Foundation

/// Where a painting's picture on Wikimedia Commons comes from, for the About screen.
struct PaintingCredit: Identifiable, Equatable, Sendable {
    /// A photo that isn't in the public domain and must be credited.
    struct License: Equatable, Sendable {
        let photographer: String
        let photographerURL: URL
        let name: String
        let url: URL
    }

    let id: URL
    /// The file's name on Commons, without its extension.
    let title: String
    /// The file's page on Commons, with its source and license.
    let page: URL
    /// nil if the photo is in the public domain or dedicated to it (CC0).
    let license: License?

    /// nil if `imageURL` isn't a Commons file.
    init?(imageURL: URL) {
        guard imageURL.host() == "commons.wikimedia.org",
              let encodedName = imageURL.path(percentEncoded: true).split(separator: "/").last,
              let name = encodedName.removingPercentEncoding,
              let page = URL(string: "https://commons.wikimedia.org/wiki/File:\(encodedName)") else { return nil }
        id = imageURL
        self.page = page
        let file = name.replacingOccurrences(of: "_", with: " ")
        title = (file as NSString).deletingPathExtension
        license = Self.photographers[file].flatMap { photographer in
            let user = photographer.replacingOccurrences(of: " ", with: "_")
            guard let photographerURL = URL(string: "https://commons.wikimedia.org/wiki/User:\(user)"),
                  let url = URL(string: "https://creativecommons.org/licenses/by-sa/4.0/") else { return nil }
            return License(photographer: photographer, photographerURL: photographerURL, name: "CC BY-SA 4.0", url: url)
        }
    }

    /// The photos under CC BY-SA 4.0, by file name. Checked for all 310 paintings on
    /// 30 December 2026; check the file page of every painting added to the database.
    private static let photographers = [
        "Dürer - Selbstbildnis im Pelzrock - im Rahmen.jpg": "Szilas",
        "Still life with plaster torso, a rose and two novels - Vincent Van Gogh.jpg": "GoldenArtists",
        "Vincent van Gogh–Portrait of Augustine Roulin.jpg": "Paradise Chronicle",
    ]
}
