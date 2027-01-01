def sub(p,a,b):
    p='ios/JigsawPuzzle/'+p; s=open(p).read(); assert s.count(a)==1,(p,a); open(p,'w').write(s.replace(a,b))
# Test build only: open a puzzle, then open, zoom and close the original at fixed times, logging the timer.
sub('JigsawPuzzleApp.swift','@State private var config: GameConfig?','@State private var config: GameConfig? = GameConfig(imageURL: URL(string: "https://commons.wikimedia.org/wiki/Special:FilePath/Van_Gogh_-_Starry_Night_-_Google_Art_Project.jpg?width=2560")!, difficulty: .normal)')
sub('Model/PuzzleGame.swift','    func tick() {','''    static var ticks = 0
    func tick() {
        if phase == .ready {
            Self.ticks += 1
            let t = Self.ticks
            if t == 5 { showOriginal = true }
            if t == 40 { NotificationCenter.default.post(name: .init("zoomTest"), object: nil) }
            if t == 75 { showOriginal = false }
            let line = "t=\\(t) elapsed=\\(elapsed) original=\\(showOriginal) paused=\\(isPaused)\\n"
            let url = URL.documentsDirectory.appending(path: "log.txt")
            try? (((try? String(contentsOf: url, encoding: .utf8)) ?? "") + line).write(to: url, atomically: true, encoding: .utf8)
        }''')
sub('Views/ZoomableImage.swift','        addGestureRecognizer(tap)\n','''        addGestureRecognizer(tap)
        NotificationCenter.default.addObserver(forName: .init("zoomTest"), object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.toggleZoom(around: CGPoint(x: image.size.width * 0.8, y: image.size.height * 0.2)) }
        }
''')
