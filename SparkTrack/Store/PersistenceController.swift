import Foundation

// MARK: - Persistance JSON locale

final class PersistenceController {
    private let fileManager = FileManager.default
    private let fileName = "sparktrack-state.json"
    private let directoryName = "SparkTrack"

    private var directoryURL: URL? {
        guard let base = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else {
            return nil
        }
        return base.appendingPathComponent(directoryName, isDirectory: true)
    }

    private var fileURL: URL? {
        directoryURL?.appendingPathComponent(fileName)
    }

    private let encoder: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return encoder
    }()

    private let decoder: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }()

    func load() -> AppSnapshot? {
        guard let fileURL, fileManager.fileExists(atPath: fileURL.path) else { return nil }
        do {
            let data = try Data(contentsOf: fileURL)
            let snapshot = try decoder.decode(AppSnapshot.self, from: data)
            // Les anciens fichiers contenaient des données d’aperçu :
            // on les ignore pour repartir d’un état réellement vide.
            guard snapshot.version >= 3 else {
                reset()
                return nil
            }
            return snapshot
        } catch {
            reset()
            return nil
        }
    }

    func save(_ snapshot: AppSnapshot) {
        guard let directoryURL, let fileURL else { return }
        do {
            try fileManager.createDirectory(at: directoryURL, withIntermediateDirectories: true)
            let data = try encoder.encode(snapshot)
            try data.write(to: fileURL, options: .atomic)
        } catch {
            // La persistance est un confort : l’application reste utilisable en mémoire.
        }
    }

    func reset() {
        guard let fileURL else { return }
        try? fileManager.removeItem(at: fileURL)
    }
}
