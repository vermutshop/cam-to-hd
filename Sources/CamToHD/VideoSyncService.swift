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
        let totalBytes = videos.reduce(Int64(0)) { $0 + $1.size }
        var copiedCount = 0
        var skippedCount = 0
        var completedBytes: Int64 = 0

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
                    completedBytes: completedBytes,
                    totalBytes: totalBytes,
                    currentFileName: video.fileName
                )
            )

            let parentFolder = destinationURL.deletingLastPathComponent()
            try fileManager.createDirectory(at: parentFolder, withIntermediateDirectories: true)

            if fileManager.fileExists(atPath: destinationURL.path) {
                skippedCount += 1
                completedBytes += video.size
                progress(
                    CopyProgress(
                        completedCount: index + 1,
                        totalCount: videos.count,
                        completedBytes: completedBytes,
                        totalBytes: totalBytes,
                        currentFileName: video.fileName
                    )
                )
                continue
            }

            let sourceURL = sourceRoot.appending(path: video.relativePath)
            let copiedBytes = try copyFile(from: sourceURL, to: destinationURL) { fileBytesCopied in
                progress(
                    CopyProgress(
                        completedCount: index,
                        totalCount: videos.count,
                        completedBytes: completedBytes + fileBytesCopied,
                        totalBytes: totalBytes,
                        currentFileName: video.fileName
                    )
                )
            }
            completedBytes += copiedBytes
            copiedCount += 1
            progress(
                CopyProgress(
                    completedCount: index + 1,
                    totalCount: videos.count,
                    completedBytes: completedBytes,
                    totalBytes: totalBytes,
                    currentFileName: video.fileName
                )
            )
        }

        progress(
            CopyProgress(
                completedCount: videos.count,
                totalCount: videos.count,
                completedBytes: totalBytes,
                totalBytes: totalBytes,
                currentFileName: videos.last?.fileName ?? ""
            )
        )

        return CopySummary(
            copiedCount: copiedCount,
            skippedCount: skippedCount,
            destinationRoot: destinationRoot
        )
    }

    private static func copyFile(
        from sourceURL: URL,
        to destinationURL: URL,
        progress: (Int64) -> Void
    ) throws -> Int64 {
        let fileManager = FileManager.default
        let chunkSize = 2 * 1024 * 1024

        guard fileManager.createFile(atPath: destinationURL.path, contents: nil) else {
            throw CocoaError(.fileWriteUnknown)
        }

        let sourceHandle = try FileHandle(forReadingFrom: sourceURL)
        let destinationHandle = try FileHandle(forWritingTo: destinationURL)
        var copiedBytes: Int64 = 0

        defer {
            try? sourceHandle.close()
            try? destinationHandle.close()
        }

        do {
            while let chunk = try sourceHandle.read(upToCount: chunkSize), !chunk.isEmpty {
                try destinationHandle.write(contentsOf: chunk)
                copiedBytes += Int64(chunk.count)
                progress(copiedBytes)
            }
            return copiedBytes
        } catch {
            try? fileManager.removeItem(at: destinationURL)
            throw error
        }
    }
}
