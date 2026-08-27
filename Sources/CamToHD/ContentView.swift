import AppKit
import SwiftUI

struct ContentView: View {
    @StateObject private var viewModel = VideoSyncViewModel()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                header
                folderSelectors
                actionArea
                summaryCards
                missingFilesList
                footer
            }
            .frame(maxWidth: 1100, alignment: .leading)
            .padding(24)
        }
        .frame(minWidth: 700, minHeight: 620)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Cam to HD")
                .font(.system(size: 28, weight: .bold))

            Text("Controla que tu material de camara ya este archivado en uno o varios discos y copia solo lo que falta al destino principal.")
                .foregroundStyle(.secondary)
        }
    }

    private var folderSelectors: some View {
        VStack(alignment: .leading, spacing: 14) {
            setupOverview

            selectionCard(
                step: "Paso 1",
                title: "Camara o tarjeta",
                subtitle: "Aqui eliges el material original que quieres comprobar.",
                path: viewModel.sourceFolder?.path,
                buttonTitle: "Elegir camara",
                iconName: "camera.fill",
                accent: Color(red: 0.10, green: 0.52, blue: 0.94)
            ) {
                viewModel.chooseSourceFolder()
            }

            selectionCard(
                step: "Paso 2",
                title: "Destino de copia",
                subtitle: "Aqui se guardaran los videos que todavia no esten archivados.",
                path: viewModel.copyDestinationFolder?.path,
                buttonTitle: "Elegir HD de copia"
                ,
                iconName: "externaldrive.fill",
                accent: Color(red: 0.15, green: 0.69, blue: 0.45)
            ) {
                viewModel.chooseCopyDestinationFolder()
            }

            destinationReviewFoldersSection
        }
    }

    private var setupOverview: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 12) {
                setupPill(number: "1", title: "Camara", subtitle: "origen")
                setupPill(number: "2", title: "HD principal", subtitle: "copia")
                setupPill(number: "3", title: "Otros discos", subtitle: "revision")
            }

            VStack(spacing: 10) {
                setupPill(number: "1", title: "Camara", subtitle: "origen")
                setupPill(number: "2", title: "HD principal", subtitle: "copia")
                setupPill(number: "3", title: "Otros discos", subtitle: "revision")
            }
        }
    }

    private func setupPill(number: String, title: String, subtitle: String) -> some View {
        HStack(spacing: 10) {
            Text(number)
                .font(.system(.headline, design: .rounded))
                .frame(width: 28, height: 28)
                .background(Color.primary.opacity(0.08))
                .clipShape(Circle())

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.headline)

                Text(subtitle.uppercased())
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(Color.white.opacity(0.04))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.secondary.opacity(0.15), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private func selectionCard(
        step: String,
        title: String,
        subtitle: String,
        path: String?,
        buttonTitle: String,
        iconName: String,
        accent: Color,
        action: @escaping () -> Void
    ) -> some View {
        HStack(alignment: .top, spacing: 16) {
            ZStack {
                RoundedRectangle(cornerRadius: 18)
                    .fill(
                        LinearGradient(
                            colors: [accent.opacity(0.95), accent.opacity(0.45)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )

                Image(systemName: iconName)
                    .font(.system(size: 24, weight: .semibold))
                    .foregroundStyle(.white)
            }
            .frame(width: 58, height: 58)

            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(step)
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(accent)

                        Text(title)
                            .font(.title3.weight(.semibold))

                        Text(subtitle)
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    selectionStateBadge(isSelected: path != nil, accent: accent)
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text(path.flatMap { URL(fileURLWithPath: $0).lastPathComponent.isEmpty ? nil : URL(fileURLWithPath: $0).lastPathComponent } ?? "Sin seleccionar")
                        .font(.system(size: 18, weight: .semibold))

                    Text(path ?? "Selecciona una carpeta para continuar.")
                        .font(.system(.caption, design: .monospaced))
                        .foregroundStyle(.secondary)
                        .textSelection(.enabled)
                        .lineLimit(3)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(14)
                .background(accent.opacity(0.08))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(accent.opacity(0.18), lineWidth: 1)
                )
                .clipShape(RoundedRectangle(cornerRadius: 12))

                HStack {
                    Text(path == nil ? "Aun no has elegido esta ubicacion." : "Ubicacion lista para analizar.")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    Spacer()

                    Button(buttonTitle, action: action)
                        .buttonStyle(.borderedProminent)
                        .tint(accent)
                }
            }
        }
        .padding(18)
        .background(
            LinearGradient(
                colors: [Color.white.opacity(0.05), Color.white.opacity(0.025)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .stroke(Color.secondary.opacity(0.15), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 18))
    }

    private func selectionStateBadge(isSelected: Bool, accent: Color) -> some View {
        HStack(spacing: 6) {
            Circle()
                .fill(isSelected ? accent : Color.secondary.opacity(0.35))
                .frame(width: 8, height: 8)

            Text(isSelected ? "Listo" : "Pendiente")
                .font(.system(size: 12, weight: .bold))
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background((isSelected ? accent : Color.secondary).opacity(0.12))
        .clipShape(Capsule())
    }

    private var destinationReviewFoldersSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top, spacing: 16) {
                ZStack {
                    RoundedRectangle(cornerRadius: 18)
                        .fill(
                            LinearGradient(
                                colors: [Color(red: 0.93, green: 0.53, blue: 0.15), Color(red: 0.73, green: 0.37, blue: 0.10)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )

                    Image(systemName: "square.stack.3d.down.right.fill")
                        .font(.system(size: 24, weight: .semibold))
                        .foregroundStyle(.white)
                }
                .frame(width: 58, height: 58)

                VStack(alignment: .leading, spacing: 12) {
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Paso 3")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundStyle(Color(red: 0.93, green: 0.53, blue: 0.15))

                            Text("Ubicaciones a revisar")
                                .font(.title3.weight(.semibold))

                            Text("Busca los videos de la camara en uno o varios HDs o carpetas. El HD de copia se incluye tambien en la revision.")
                                .foregroundStyle(.secondary)
                        }

                        Spacer()

                        selectionStateBadge(
                            isSelected: !viewModel.effectiveDestinationReviewFolders.isEmpty,
                            accent: Color(red: 0.93, green: 0.53, blue: 0.15)
                        )
                    }

                    HStack(spacing: 8) {
                        Button("Usar solo HD de copia") {
                            viewModel.useOnlyCopyDestinationForReview()
                        }
                        .disabled(viewModel.copyDestinationFolder == nil)

                        Button("Anadir ubicaciones") {
                            viewModel.addDestinationReviewFolders()
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(Color(red: 0.93, green: 0.53, blue: 0.15))
                    }

                    reviewSummaryPanel

                    if !viewModel.effectiveDestinationReviewFolders.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            ForEach(viewModel.effectiveDestinationReviewFolders, id: \.path) { folder in
                                HStack(spacing: 12) {
                                    Image(systemName: folder.path == viewModel.copyDestinationFolder?.path ? "externaldrive.fill.badge.checkmark" : "externaldrive.fill")
                                        .foregroundStyle(folder.path == viewModel.copyDestinationFolder?.path ? Color(red: 0.15, green: 0.69, blue: 0.45) : .secondary)
                                        .frame(width: 24)

                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(folder.lastPathComponent.isEmpty ? folder.path : folder.lastPathComponent)
                                            .font(.headline)

                                        Text(folder.path)
                                            .font(.system(.caption, design: .monospaced))
                                            .foregroundStyle(.secondary)
                                            .textSelection(.enabled)
                                    }

                                    Spacer()

                                    if folder.path == viewModel.copyDestinationFolder?.path {
                                        Text("Copia")
                                            .font(.system(size: 11, weight: .bold))
                                            .padding(.horizontal, 8)
                                            .padding(.vertical, 5)
                                            .background(Color(red: 0.15, green: 0.69, blue: 0.45).opacity(0.14))
                                            .clipShape(Capsule())
                                    }

                                    Button("Quitar") {
                                        viewModel.removeDestinationReviewFolder(folder)
                                    }
                                    .disabled(folder.path == viewModel.copyDestinationFolder?.path)
                                }
                                .padding(12)
                                .background(Color.white.opacity(0.04))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12)
                                        .stroke(Color.secondary.opacity(0.12), lineWidth: 1)
                                )
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                            }
                        }
                    }
                }
            }
        }
        .padding(18)
        .background(
            LinearGradient(
                colors: [Color.white.opacity(0.05), Color.white.opacity(0.025)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .stroke(Color.secondary.opacity(0.15), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 18))
    }

    private var reviewSummaryPanel: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("\(viewModel.effectiveDestinationReviewFolders.count)")
                    .font(.system(size: 28, weight: .semibold))

                Text(viewModel.effectiveDestinationReviewFolders.count == 1 ? "ubicacion revisada" : "ubicaciones revisadas")
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Text(viewModel.destinationReviewSummary)
                .font(.system(.caption, design: .monospaced))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.trailing)
                .textSelection(.enabled)
        }
        .padding(14)
        .background(Color(red: 0.93, green: 0.53, blue: 0.15).opacity(0.08))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color(red: 0.93, green: 0.53, blue: 0.15).opacity(0.16), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private var actionArea: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .top, spacing: 14) {
                analysisPanel
                copyPanel
            }

            VStack(alignment: .leading, spacing: 14) {
                analysisPanel
                copyPanel
            }
        }
    }

    private var summaryCards: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 220), spacing: 12)], spacing: 12) {
            summaryCard(title: "En camara", value: "\(viewModel.sourceVideos.count)", subtitle: "videos detectados")
            summaryCard(title: "Ya en destinos", value: "\(viewModel.cameraVideosAlreadyInDestinationCount)", subtitle: "videos de la camara ya encontrados")
            summaryCard(title: "Pendientes", value: "\(viewModel.missingVideos.count)", subtitle: "videos de la camara por copiar")
        }
    }

    private func summaryCard(title: String, value: String, subtitle: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.headline)
                .foregroundStyle(.secondary)

            Text(value)
                .font(.system(size: 30, weight: .semibold))

            Text(subtitle)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Color(nsColor: .windowBackgroundColor))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(Color.secondary.opacity(0.15), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    private var analysisPanel: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Image(systemName: "magnifyingglass.circle.fill")
                    .foregroundStyle(Color(red: 0.10, green: 0.52, blue: 0.94))
                    .font(.system(size: 22))

                VStack(alignment: .leading, spacing: 4) {
                    Text("Analizar primero")
                        .font(.title3.weight(.semibold))

                    Text("Comprueba que videos de la camara ya existen antes de copiar nada.")
                        .foregroundStyle(.secondary)
                }
            }

            Toggle("Mantener estructura de carpetas", isOn: $viewModel.preserveFolderStructure)
                .toggleStyle(.switch)

            Button("Analizar ubicaciones") {
                Task {
                    await viewModel.scanFolders()
                }
            }
            .buttonStyle(.borderedProminent)
            .tint(Color(red: 0.10, green: 0.52, blue: 0.94))
            .disabled(!viewModel.canScan)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(Color.white.opacity(0.04))
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .stroke(Color.secondary.opacity(0.15), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 18))
    }

    private var copyPanel: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Image(systemName: "arrow.down.circle.fill")
                    .foregroundStyle(Color(red: 0.15, green: 0.69, blue: 0.45))
                    .font(.system(size: 22))

                VStack(alignment: .leading, spacing: 4) {
                    Text("Copiar lo que falta")
                        .font(.title3.weight(.semibold))

                    Text("Elige el HD activo de copia y lanza la transferencia de los videos pendientes.")
                        .foregroundStyle(.secondary)
                }
            }

            if let progress = viewModel.copyProgress {
                transferProgressCard(progress)
            }

            if viewModel.copyDestinationChoices.count > 1 {
                VStack(alignment: .leading, spacing: 8) {
                    Text("HD de copia activo")
                        .font(.headline)

                    Picker("HD de copia activo", selection: Binding(
                        get: { viewModel.copyDestinationSelectionPath },
                        set: { newValue in
                            guard let folder = viewModel.copyDestinationChoices.first(where: { $0.path == newValue }) else { return }
                            viewModel.selectCopyDestination(folder)
                        }
                    )) {
                        ForEach(viewModel.copyDestinationChoices, id: \.path) { folder in
                            Text(folder.lastPathComponent.isEmpty ? folder.path : folder.lastPathComponent)
                                .tag(folder.path)
                        }
                    }
                    .pickerStyle(.menu)
                }
            }

            VStack(alignment: .leading, spacing: 6) {
                Text(viewModel.activeCopyDestinationName)
                    .font(.system(size: 20, weight: .semibold))

                Text(viewModel.copyDestinationFolder?.path ?? "Selecciona un destino de copia.")
                    .font(.system(.caption, design: .monospaced))
                    .foregroundStyle(.secondary)
                    .textSelection(.enabled)
                    .lineLimit(3)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14)
            .background(Color(red: 0.15, green: 0.69, blue: 0.45).opacity(0.10))
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(Color(red: 0.15, green: 0.69, blue: 0.45).opacity(0.18), lineWidth: 1)
            )
                .clipShape(RoundedRectangle(cornerRadius: 12))

            copyTargetConfigurator

            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(viewModel.missingVideos.count)")
                        .font(.system(size: 26, weight: .bold))

                    Text(viewModel.missingVideos.count == 1 ? "video pendiente para copiar" : "videos pendientes para copiar")
                        .foregroundStyle(.secondary)
                }

                Spacer()
            }

            Button {
                Task {
                    await viewModel.copyMissingVideos()
                }
            } label: {
                HStack {
                    Image(systemName: "arrow.down.circle.fill")
                    Text(viewModel.missingVideos.isEmpty ? "No hay nada pendiente" : "Copiar faltantes a la carpeta final")
                        .fontWeight(.bold)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
            }
            .buttonStyle(.borderedProminent)
            .tint(Color(red: 0.15, green: 0.69, blue: 0.45))
            .controlSize(.large)
            .disabled(!viewModel.canCopy)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(
            LinearGradient(
                colors: [Color(red: 0.15, green: 0.69, blue: 0.45).opacity(0.10), Color.white.opacity(0.03)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .stroke(Color(red: 0.15, green: 0.69, blue: 0.45).opacity(0.22), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 18))
    }

    private var copyTargetConfigurator: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Ubicacion final de descarga")
                .font(.headline)

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 170), spacing: 10)], spacing: 10) {
                ForEach(CopyTargetMode.allCases) { mode in
                    Button {
                        viewModel.selectCopyTargetMode(mode)
                    } label: {
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Image(systemName: copyTargetModeIcon(for: mode))
                                    .font(.system(size: 16, weight: .semibold))

                                Spacer()

                                if viewModel.copyTargetMode == mode {
                                    Image(systemName: "checkmark.circle.fill")
                                        .font(.system(size: 15, weight: .bold))
                                }
                            }

                            Text(mode.title)
                                .font(.system(size: 15, weight: .semibold))

                            Text(mode.subtitle)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.leading)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(12)
                        .background(viewModel.copyTargetMode == mode ? Color(red: 0.15, green: 0.69, blue: 0.45).opacity(0.16) : Color.white.opacity(0.04))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(
                                    viewModel.copyTargetMode == mode
                                        ? Color(red: 0.15, green: 0.69, blue: 0.45).opacity(0.34)
                                        : Color.secondary.opacity(0.12),
                                    lineWidth: 1
                                )
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .buttonStyle(.plain)
                }
            }

            switch viewModel.copyTargetMode {
            case .driveRoot:
                copyTargetHintCard(
                    title: "Se copiara en el destino activo",
                    body: viewModel.copyDestinationFolder?.path ?? "Selecciona un HD de copia para activar esta opcion."
                )
            case .existingFolder:
                VStack(alignment: .leading, spacing: 10) {
                    Button("Elegir carpeta final dentro del HD") {
                        viewModel.chooseExistingCopyTargetFolder()
                    }
                    .buttonStyle(.bordered)
                    .disabled(viewModel.copyDestinationFolder == nil)

                    copyTargetHintCard(
                        title: viewModel.selectedCopyTargetFolder?.lastPathComponent.isEmpty == false
                            ? viewModel.selectedCopyTargetFolder?.lastPathComponent ?? "Sin carpeta elegida"
                            : "Sin carpeta elegida",
                        body: viewModel.selectedCopyTargetFolder?.path ?? viewModel.copyTargetValidationMessage
                    )
                }
            case .newFolder:
                VStack(alignment: .leading, spacing: 10) {
                    TextField("Nombre de la carpeta nueva", text: $viewModel.newCopyFolderName)
                        .textFieldStyle(.roundedBorder)

                    copyTargetHintCard(
                        title: viewModel.normalizedNewCopyFolderName ?? "Nombre pendiente",
                        body: viewModel.resolvedCopyDestinationFolder?.path ?? viewModel.copyTargetValidationMessage
                    )
                }
            }
        }
    }

    private func transferProgressCard(_ progress: CopyProgress) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Label("Transferencia en curso", systemImage: "arrow.left.arrow.right.circle.fill")
                        .font(.headline)
                        .foregroundStyle(Color(red: 0.15, green: 0.69, blue: 0.45))

                    Text(progress.currentFileName)
                        .font(.system(.subheadline, design: .monospaced))
                        .lineLimit(1)
                }

                Spacer()

                Text(progress.fractionCompleted, format: .percent.precision(.fractionLength(0)))
                    .font(.system(size: 28, weight: .bold, design: .rounded))
            }

            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.primary.opacity(0.10))

                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [Color(red: 0.11, green: 0.78, blue: 0.48), Color(red: 0.08, green: 0.48, blue: 0.94)],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: max(8, geometry.size.width * progress.fractionCompleted))
                        .animation(.easeInOut(duration: 0.2), value: progress.fractionCompleted)
                }
            }
            .frame(height: 14)

            HStack(spacing: 18) {
                progressDetail(
                    title: "Completados",
                    value: "\(progress.completedCount)/\(progress.totalCount)"
                )
                progressDetail(
                    title: "Pendientes",
                    value: "\(progress.remainingCount)"
                )
                progressDetail(
                    title: "Transferido",
                    value: ByteCountFormatter.string(fromByteCount: progress.completedBytes, countStyle: .file)
                )

                Spacer()

                VStack(alignment: .trailing, spacing: 3) {
                    Text(viewModel.estimatedTimeRemaining(for: progress))
                        .font(.subheadline.weight(.semibold))

                    if let speed = viewModel.copySpeed(for: progress) {
                        Text(speed)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .padding(16)
        .background(Color(red: 0.15, green: 0.69, blue: 0.45).opacity(0.13))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(Color(red: 0.15, green: 0.69, blue: 0.45).opacity(0.35), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    private func progressDetail(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title.uppercased())
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(.secondary)

            Text(value)
                .font(.subheadline.weight(.semibold))
        }
    }

    private func copyTargetHintCard(title: String, body: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.system(size: 16, weight: .semibold))

            Text(body)
                .font(.system(.caption, design: .monospaced))
                .foregroundStyle(.secondary)
                .textSelection(.enabled)
                .lineLimit(4)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Color.white.opacity(0.04))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.secondary.opacity(0.12), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private func copyTargetModeIcon(for mode: CopyTargetMode) -> String {
        switch mode {
        case .driveRoot:
            return "externaldrive.fill"
        case .existingFolder:
            return "folder.fill"
        case .newFolder:
            return "folder.badge.plus"
        }
    }

    private var missingFilesList: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Videos pendientes")
                    .font(.title3.weight(.semibold))

                Spacer()

                if let lastScanDate = viewModel.lastScanDate {
                    Text(lastScanDate.formatted(date: .numeric, time: .shortened))
                        .foregroundStyle(.secondary)
                }
            }

            if viewModel.missingVideos.isEmpty {
                emptyPendingState
            } else {
                Text("Pulsa un vídeo para abrirlo y revisarlo antes de copiarlo.")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                List(viewModel.missingVideos) { video in
                    Button {
                        NSWorkspace.shared.open(video.url)
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 5) {
                                Text(video.fileName)
                                    .font(.headline)

                                Text(video.relativePath)
                                    .font(.system(.caption, design: .monospaced))
                                    .foregroundStyle(.secondary)
                                    .textSelection(.enabled)

                                Label(video.creationDateLabel, systemImage: "calendar")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }

                            Spacer()

                            VStack(alignment: .trailing, spacing: 6) {
                                Text(ByteCountFormatter.string(fromByteCount: video.size, countStyle: .file))
                                    .foregroundStyle(.secondary)

                                Image(systemName: "play.rectangle")
                                    .foregroundStyle(.tint)
                            }
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .padding(.vertical, 4)
                }
                .frame(minHeight: 220)
            }
        }
    }

    private var emptyPendingState: some View {
        VStack(spacing: 14) {
            Image(systemName: "checkmark.circle")
                .font(.system(size: 44))
                .foregroundStyle(.secondary)

            Text("Todo lo de la camara ya esta en las ubicaciones revisadas")
                .font(.title3.weight(.semibold))
                .multilineTextAlignment(.center)

            Text("Los videos extra que ya existan en esos HDs o carpetas no se consideran un problema.")
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 520)
        }
        .frame(maxWidth: .infinity, minHeight: 220)
        .padding(24)
        .background(Color.white.opacity(0.04))
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .stroke(Color.secondary.opacity(0.12), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 18))
    }

    private var footer: some View {
        VStack(alignment: .leading, spacing: 10) {
            if viewModel.isScanning {
                ProgressView()
            }

            Text(viewModel.statusMessage)
                .foregroundStyle(.secondary)

            Text("La comprobacion es solo de camara hacia los destinos revisados.")
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
        .padding(.top, 6)
    }
}
