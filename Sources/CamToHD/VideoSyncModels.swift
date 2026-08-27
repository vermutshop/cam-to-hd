import Foundation

enum CopyTargetMode: String, CaseIterable, Identifiable {
    case driveRoot
    case existingFolder
    case newFolder

    var id: String { rawValue }

    var title: String {
        switch self {
        case .driveRoot:
            return "Raiz del HD"
        case .existingFolder:
            return "Carpeta existente"
        case .newFolder:
            return "Carpeta nueva"
        }
    }

    var subtitle: String {
        switch self {
        case .driveRoot:
            return "Copiar directamente al destino activo"
        case .existingFolder:
            return "Elegir una carpeta ya creada dentro del HD"
        case .newFolder:
            return "Crear una carpeta nueva para esta descarga"
        }
    }
}

struct VideoFile: Identifiable, Hashable, Sendable {
    let id: String
    let url: URL
    let relativePath: String
    let fileName: String
    let size: Int64
    let createdAt: Date?

    init(url: URL, relativePath: String, size: Int64, createdAt: Date?) {
        self.id = relativePath
        self.url = url
        self.relativePath = relativePath
        self.fileName = url.lastPathComponent
        self.size = size
        self.createdAt = createdAt
    }

    var comparisonKey: String {
        "\(fileName.lowercased())::\(size)"
    }

    var creationDateLabel: String {
        guard let createdAt else { return "Fecha del archivo no disponible" }
        return "Creado: \(createdAt.formatted(date: .abbreviated, time: .shortened))"
    }
}

struct ScanSummary: Sendable {
    let sourceVideos: [VideoFile]
    let destinationVideos: [VideoFile]
    let missingVideos: [VideoFile]
    let scannedDestinationRoots: [URL]
}

struct CopyProgress: Sendable {
    let completedCount: Int
    let totalCount: Int
    let completedBytes: Int64
    let totalBytes: Int64
    let currentFileName: String

    var fractionCompleted: Double {
        guard totalBytes > 0 else { return 0 }
        return min(1, Double(completedBytes) / Double(totalBytes))
    }

    var remainingCount: Int {
        max(0, totalCount - completedCount)
    }
}

struct CopySummary: Sendable {
    let copiedCount: Int
    let skippedCount: Int
    let destinationRoot: URL
}
