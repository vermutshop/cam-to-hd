import Foundation

enum VideoSyncError: LocalizedError {
    case sourceFolderMissing
    case destinationFolderMissing
    case destinationReviewFoldersMissing

    var errorDescription: String? {
        switch self {
        case .sourceFolderMissing:
            "Selecciona primero la carpeta de origen."
        case .destinationFolderMissing:
            "Selecciona primero el HD o carpeta donde quieres copiar."
        case .destinationReviewFoldersMissing:
            "Selecciona al menos una ubicacion para revisar."
        }
    }
}

enum VideoSyncService {
    static let supportedExtensions: Set<String> = [
        "avi", "braw", "m4v", "mkv", "mov", "mp4", "mpeg", "mpg", "mts", "mxf", "r3d", "wmv"
    ]

    static func scan(sourceRoot: URL, destinationRoots: [URL]) throws -> ScanSummary {
        let sourceVideos = try scanVideoFiles(in: sourceRoot)
        let destinationVideos = try scanVideoFiles(in: destinationRoots)
        let missingVideos = missingVideos(from: sourceVideos, comparedTo: destinationVideos)

        return ScanSummary(
            sourceVideos: sourceVideos,
            destinationVideos: destinationVideos,
            missingVideos: missingVideos,
            scannedDestinationRoots: destinationRoots
        )
    }

    static func missingVideos(from sourceVideos: [VideoFile], comparedTo destinationVideos: [VideoFile]) -> [VideoFile] {
        let destinationKeys = Set(destinationVideos.map(\.comparisonKey))

        return sourceVideos
            .filter { !destinationKeys.contains($0.comparisonKey) }
            .sorted {
                if $0.fileName == $1.fileName {
                    return $0.relativePath.localizedStandardCompare($1.relativePath) == .orderedAscending
                }

                return $0.fileName.localizedStandardCompare($1.fileName) == .orderedAscending
            }
    }

    static func scanVideoFiles(in root: URL) throws -> [VideoFile] {
        let keys: [URLResourceKey] = [
            .isRegularFileKey,
            .creationDateKey,
            .contentModificationDateKey,
            .fileSizeKey,
        ]
        let enumerator = FileManager.default.enumerator(
            at: root,
            includingPropertiesForKeys: keys,
            options: [.skipsHiddenFiles, .skipsPackageDescendants]
        )

        var files: [VideoFile] = []

        while let item = enumerator?.nextObject() as? URL {
            let values = try item.resourceValues(forKeys: Set(keys))
            guard values.isRegularFile == true else { continue }

            let fileExtension = item.pathExtension.lowercased()
            guard supportedExtensions.contains(fileExtension) else { continue }

            let relativePath = item.path.replacingOccurrences(of: root.path + "/", with: "")
            let size = Int64(values.fileSize ?? 0)

            files.append(
                VideoFile(
                    url: item,
                    relativePath: relativePath,
                    size: size,
                    // Algunas tarjetas no exponen fecha de creación; usamos la modificación como alternativa.
                    createdAt: values.creationDate ?? values.contentModificationDate
                )
            )
        }

        return files
    }

    static func scanVideoFiles(in roots: [URL]) throws -> [VideoFile] {
        try roots.flatMap { try scanVideoFiles(in: $0) }
    }

    static func copyMissingVideos(
        _ videos: [VideoFile],
        sourceRoot: URL,
        destinationRoot: URL,
        preserveFolderStructure: Bool,
        progress: @Sendable (CopyProgress) -> Void
    ) throws -> CopySummary {
        let fileManager = FileManager.default
        var copiedCount = 0
        var skippedCount = 0

        for (index, video) in videos.enumerated() {
            let destinationURL: URL

            if preserveFolderStructure {
                destinationURL = destinationRoot.appending(path: video.relativePath)
            } else {
                destinationURL = destinationRoot.appending(path: video.fileName)
            }

            progress(
                CopyProgress(
                    completedCount: index,
                    totalCount: videos.count,
                    currentFileName: video.fileName
                )
            )

            let parentFolder = destinationURL.deletingLastPathComponent()
            try fileManager.createDirectory(at: parentFolder, withIntermediateDirectories: true)

            if fileManager.fileExists(atPath: destinationURL.path) {
                skippedCount += 1
                continue
            }

            let sourceURL = sourceRoot.appending(path: video.relativePath)
            try fileManager.copyItem(at: sourceURL, to: destinationURL)
            copiedCount += 1
        }

        progress(
            CopyProgress(
                completedCount: videos.count,
                totalCount: videos.count,
                currentFileName: videos.last?.fileName ?? ""
            )
        )

        return CopySummary(
            copiedCount: copiedCount,
            skippedCount: skippedCount,
            destinationRoot: destinationRoot
        )
    }
}
