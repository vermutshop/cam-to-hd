import AppKit
import Combine
import Foundation

@MainActor
final class VideoSyncViewModel: ObservableObject {
    @Published var sourceFolder: URL?
    @Published var copyDestinationFolder: URL?
    @Published var destinationReviewFolders: [URL] = []
    @Published var copyTargetMode: CopyTargetMode = .driveRoot
    @Published var selectedCopyTargetFolder: URL?
    @Published var newCopyFolderName = ""
    @Published var sourceVideos: [VideoFile] = []
    @Published var destinationVideos: [VideoFile] = []
    @Published var missingVideos: [VideoFile] = []
    @Published var preserveFolderStructure = true
    @Published var isScanning = false
    @Published var isCopying = false
    @Published var progressValue = 0.0
    @Published var statusMessage = "Selecciona la carpeta de la camara, el destino de copia y los HDs o carpetas a revisar."
    @Published var lastScanDate: Date?

    func chooseSourceFolder() {
        if let selected = pickFolder(title: "Selecciona la carpeta de origen") {
            sourceFolder = selected
        }
    }

    func chooseCopyDestinationFolder() {
        if let selected = pickFolder(title: "Selecciona la carpeta de destino") {
            copyDestinationFolder = selected
            normalizeCopyTargetSelection(for: selected)

            if destinationReviewFolders.isEmpty {
                destinationReviewFolders = [selected]
            }
        }
    }

    func addDestinationReviewFolders() {
        let selectedFolders = pickFolders(title: "Selecciona uno o varios HDs o carpetas a revisar")
        guard !selectedFolders.isEmpty else { return }

        let existingPaths = Set(destinationReviewFolders.map(\.path))
        let newFolders = selectedFolders.filter { !existingPaths.contains($0.path) }
        destinationReviewFolders.append(contentsOf: newFolders)
    }

    func removeDestinationReviewFolder(_ folder: URL) {
        destinationReviewFolders.removeAll { $0.path == folder.path }
    }

    func useOnlyCopyDestinationForReview() {
        if let copyDestinationFolder {
            destinationReviewFolders = [copyDestinationFolder]
        }
    }

    func selectCopyDestination(_ folder: URL) {
        copyDestinationFolder = folder
        normalizeCopyTargetSelection(for: folder)
    }

    func selectCopyTargetMode(_ mode: CopyTargetMode) {
        copyTargetMode = mode

        if mode != .existingFolder {
            selectedCopyTargetFolder = nil
        }
    }

    func chooseExistingCopyTargetFolder() {
        guard let copyDestinationFolder else {
            statusMessage = VideoSyncError.destinationFolderMissing.localizedDescription
            return
        }

        guard let selected = pickFolder(
            title: "Selecciona la carpeta final dentro del HD activo",
            startingAt: copyDestinationFolder
        ) else {
            return
        }

        guard isFolder(selected, inside: copyDestinationFolder) else {
            statusMessage = "La carpeta final debe estar dentro del HD o carpeta de copia activa."
            return
        }

        selectedCopyTargetFolder = selected
        copyTargetMode = .existingFolder
    }

    func scanFolders() async {
        guard let sourceFolder else {
            statusMessage = VideoSyncError.sourceFolderMissing.localizedDescription
            return
        }

        guard copyDestinationFolder != nil else {
            statusMessage = VideoSyncError.destinationFolderMissing.localizedDescription
            return
        }

        let reviewFolders = effectiveDestinationReviewFolders
        guard !reviewFolders.isEmpty else {
            statusMessage = VideoSyncError.destinationReviewFoldersMissing.localizedDescription
            return
        }

        isScanning = true
        statusMessage = "Escaneando videos..."

        do {
            let summary = try await Task.detached(priority: .userInitiated) {
                try VideoSyncService.scan(sourceRoot: sourceFolder, destinationRoots: reviewFolders)
            }.value

            sourceVideos = summary.sourceVideos
            destinationVideos = summary.destinationVideos
            missingVideos = summary.missingVideos
            lastScanDate = Date()

            if missingVideos.isEmpty {
                statusMessage = "Todo lo de la camara ya esta guardado en las ubicaciones revisadas. Los videos extra se ignoran."
            } else {
                statusMessage = "He encontrado \(missingVideos.count) videos de la camara que aun no estan en ninguna de las ubicaciones revisadas."
            }
        } catch {
            statusMessage = "No he podido escanear las carpetas: \(error.localizedDescription)"
        }

        isScanning = false
    }

    func copyMissingVideos() async {
        guard let sourceFolder else {
            statusMessage = VideoSyncError.sourceFolderMissing.localizedDescription
            return
        }

        guard copyDestinationFolder != nil else {
            statusMessage = VideoSyncError.destinationFolderMissing.localizedDescription
            return
        }

        guard let finalCopyDestination = resolvedCopyDestinationFolder else {
            statusMessage = copyTargetValidationMessage
            return
        }

        guard !missingVideos.isEmpty else {
            statusMessage = "No hay videos pendientes para copiar."
            return
        }

        isCopying = true
        progressValue = 0
        statusMessage = "Copiando al HD solo los videos que faltan de la camara..."

        do {
            let preserveFolderStructure = preserveFolderStructure
            let videosToCopy = missingVideos

            let summary = try await Task.detached(priority: .userInitiated) {
                try VideoSyncService.copyMissingVideos(
                    videosToCopy,
                    sourceRoot: sourceFolder,
                    destinationRoot: finalCopyDestination,
                    preserveFolderStructure: preserveFolderStructure
                ) { progress in
                    Task { @MainActor in
                        self.progressValue = progress.fractionCompleted
                        self.statusMessage = progress.totalCount == 0
                            ? "No hay trabajo pendiente."
                            : "Copiando \(progress.completedCount)/\(progress.totalCount): \(progress.currentFileName)"
                    }
                }
            }.value

            statusMessage = "Copia completada. \(summary.copiedCount) videos de la camara copiados al HD, \(summary.skippedCount) omitidos."
            await scanFolders()
        } catch {
            statusMessage = "No he podido copiar los videos: \(error.localizedDescription)"
        }

        isCopying = false
        progressValue = 0
    }

    var canScan: Bool {
        !isScanning && !isCopying && sourceFolder != nil && copyDestinationFolder != nil && !effectiveDestinationReviewFolders.isEmpty
    }

    var canCopy: Bool {
        !isScanning && !isCopying && !missingVideos.isEmpty && sourceFolder != nil && resolvedCopyDestinationFolder != nil
    }

    var cameraVideosAlreadyInDestinationCount: Int {
        max(0, sourceVideos.count - missingVideos.count)
    }

    var effectiveDestinationReviewFolders: [URL] {
        let baseFolders = [copyDestinationFolder].compactMap { $0 } + destinationReviewFolders
        return uniqueFolders(from: baseFolders)
    }

    var destinationReviewSummary: String {
        let folders = effectiveDestinationReviewFolders

        if folders.isEmpty {
            return "Sin seleccionar"
        }

        if folders.count == 1 {
            return folders[0].path
        }

        return "\(folders.count) ubicaciones seleccionadas"
    }

    var copyDestinationChoices: [URL] {
        effectiveDestinationReviewFolders
    }

    var copyDestinationSelectionPath: String {
        copyDestinationFolder?.path ?? ""
    }

    var activeCopyDestinationName: String {
        guard let copyDestinationFolder else { return "Sin seleccionar" }
        return copyDestinationFolder.lastPathComponent.isEmpty ? copyDestinationFolder.path : copyDestinationFolder.lastPathComponent
    }

    var resolvedCopyDestinationFolder: URL? {
        guard let copyDestinationFolder else { return nil }

        switch copyTargetMode {
        case .driveRoot:
            return copyDestinationFolder
        case .existingFolder:
            guard let selectedCopyTargetFolder, isFolder(selectedCopyTargetFolder, inside: copyDestinationFolder) else {
                return nil
            }
            return selectedCopyTargetFolder
        case .newFolder:
            guard let folderName = normalizedNewCopyFolderName else {
                return nil
            }
            return copyDestinationFolder.appending(path: folderName, directoryHint: .isDirectory)
        }
    }

    var copyTargetValidationMessage: String {
        switch copyTargetMode {
        case .driveRoot:
            return "Se copiara directamente dentro del HD activo."
        case .existingFolder:
            return selectedCopyTargetFolder == nil
                ? "Elige una carpeta existente dentro del HD activo."
                : "La carpeta final elegida debe seguir dentro del HD activo."
        case .newFolder:
            return normalizedNewCopyFolderName == nil
                ? "Escribe un nombre valido para la carpeta nueva."
                : "La carpeta nueva se creara automaticamente al copiar."
        }
    }

    var normalizedNewCopyFolderName: String? {
        let trimmed = newCopyFolderName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        guard !trimmed.contains("/") && !trimmed.contains(":") else { return nil }
        guard trimmed != "." && trimmed != ".." else { return nil }
        return trimmed
    }

    private func pickFolder(title: String, startingAt directory: URL? = nil) -> URL? {
        let panel = NSOpenPanel()
        panel.title = title
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = false
        panel.directoryURL = directory

        return panel.runModal() == .OK ? panel.url : nil
    }

    private func pickFolders(title: String) -> [URL] {
        let panel = NSOpenPanel()
        panel.title = title
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = true

        return panel.runModal() == .OK ? panel.urls : []
    }

    private func uniqueFolders(from folders: [URL]) -> [URL] {
        var seenPaths = Set<String>()

        return folders.filter { folder in
            let inserted = seenPaths.insert(folder.path).inserted
            return inserted
        }
    }

    private func normalizeCopyTargetSelection(for root: URL) {
        if let selectedFolder = selectedCopyTargetFolder, !isFolder(selectedFolder, inside: root) {
            selectedCopyTargetFolder = nil
            if copyTargetMode == .existingFolder {
                copyTargetMode = .driveRoot
            }
        }
    }

    private func isFolder(_ folder: URL, inside root: URL) -> Bool {
        let folderPath = folder.standardizedFileURL.path
        let rootPath = root.standardizedFileURL.path

        return folderPath == rootPath || folderPath.hasPrefix(rootPath + "/")
    }
}
