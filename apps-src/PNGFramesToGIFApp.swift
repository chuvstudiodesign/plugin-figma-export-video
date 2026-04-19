import AppKit

final class PNGFramesToGIFApp: NSObject, NSApplicationDelegate {
  private var window: NSWindow!
  private var controller: MainViewController!

  func applicationDidFinishLaunching(_ notification: Notification) {
    NSApp.setActivationPolicy(.regular)
    if let icon = Bundle.main.image(forResource: "AppIcon") {
      NSApp.applicationIconImage = icon
    }

    controller = MainViewController()
    window = NSWindow(
      contentRect: NSRect(x: 0, y: 0, width: 760, height: 560),
      styleMask: [.titled, .closable, .miniaturizable],
      backing: .buffered,
      defer: false
    )
    window.center()
    window.title = "PNG Frames to GIF"
    window.titlebarAppearsTransparent = true
    window.isMovableByWindowBackground = true
    window.backgroundColor = .clear
    window.contentViewController = controller
    window.makeKeyAndOrderFront(nil)
    NSApp.activate(ignoringOtherApps: true)
  }

  func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
    true
  }
}

let app = NSApplication.shared
let delegate = PNGFramesToGIFApp()
app.delegate = delegate
app.setActivationPolicy(.regular)
app.run()

final class MainViewController: NSViewController {
  private let titleLabel = NSTextField(labelWithString: "PNG Frames to GIF")
  private let subtitleLabel = NSTextField(labelWithString: "Converte sequências PNG para GIF em 60 FPS com paleta otimizada e dithering de alta qualidade.")
  private let iconView = NSImageView()
  private let inputValueLabel = NSTextField(labelWithString: "Nenhuma pasta selecionada")
  private let outputValueLabel = NSTextField(labelWithString: "Nenhum arquivo de saída selecionado")
  private let statusLabel = NSTextField(labelWithString: "Escolha a pasta dos PNGs e o destino do GIF.")
  private let activityIndicator = NSProgressIndicator()
  private let chooseInputButton = NSButton(title: "Escolher pasta de frames", target: nil, action: nil)
  private let chooseOutputButton = NSButton(title: "Escolher saída do GIF", target: nil, action: nil)
  private let convertButton = NSButton(title: "Gerar GIF", target: nil, action: nil)

  private var inputFolderURL: URL? {
    didSet { updateUIState() }
  }

  private var outputFileURL: URL? {
    didSet { updateUIState() }
  }

  private var isConverting = false {
    didSet { updateUIState() }
  }

  override func loadView() {
    view = NSView()
  }

  override func viewDidLoad() {
    super.viewDidLoad()
    setupView()
    updateUIState()
  }

  private func setupView() {
    let background = NSVisualEffectView()
    background.translatesAutoresizingMaskIntoConstraints = false
    background.material = .hudWindow
    background.blendingMode = .behindWindow
    background.state = .active
    view.addSubview(background)

    let glow = GlowView()
    glow.translatesAutoresizingMaskIntoConstraints = false
    background.addSubview(glow)

    let card = NSVisualEffectView()
    card.translatesAutoresizingMaskIntoConstraints = false
    card.material = .popover
    card.blendingMode = .withinWindow
    card.state = .active
    card.wantsLayer = true
    card.layer?.cornerRadius = 28
    card.layer?.borderWidth = 1
    card.layer?.borderColor = NSColor.white.withAlphaComponent(0.18).cgColor
    background.addSubview(card)

    let stack = NSStackView()
    stack.translatesAutoresizingMaskIntoConstraints = false
    stack.orientation = .vertical
    stack.spacing = 18
    stack.edgeInsets = NSEdgeInsets(top: 26, left: 26, bottom: 26, right: 26)
    card.addSubview(stack)

    titleLabel.font = .systemFont(ofSize: 28, weight: .semibold)
    titleLabel.textColor = NSColor.white.withAlphaComponent(0.96)

    subtitleLabel.font = .systemFont(ofSize: 13, weight: .regular)
    subtitleLabel.textColor = NSColor.white.withAlphaComponent(0.72)
    subtitleLabel.maximumNumberOfLines = 2
    subtitleLabel.lineBreakMode = .byWordWrapping

    iconView.image = Bundle.main.image(forResource: "AppIcon")
    iconView.imageScaling = .scaleProportionallyUpOrDown
    iconView.translatesAutoresizingMaskIntoConstraints = false
    iconView.wantsLayer = true
    iconView.layer?.cornerRadius = 28

    let headerTextStack = NSStackView(views: [titleLabel, subtitleLabel])
    headerTextStack.orientation = .vertical
    headerTextStack.spacing = 6

    let headerRow = NSStackView(views: [iconView, headerTextStack])
    headerRow.orientation = .horizontal
    headerRow.alignment = .centerY
    headerRow.spacing = 16
    stack.addArrangedSubview(headerRow)

    stack.addArrangedSubview(makeInfoCard(
      title: "Frames de entrada",
      body: "Use uma pasta com PNGs nomeados em ordem, por exemplo 000.png até 1199.png.",
      valueLabel: inputValueLabel,
      button: chooseInputButton
    ))

    stack.addArrangedSubview(makeInfoCard(
      title: "Arquivo de saída",
      body: "Escolha onde o GIF final vai ser salvo. A extensão .gif é adicionada automaticamente se faltar.",
      valueLabel: outputValueLabel,
      button: chooseOutputButton
    ))

    let footerCard = NSVisualEffectView()
    footerCard.material = .sidebar
    footerCard.blendingMode = .withinWindow
    footerCard.state = .active
    footerCard.wantsLayer = true
    footerCard.layer?.cornerRadius = 24
    footerCard.layer?.borderWidth = 1
    footerCard.layer?.borderColor = NSColor.white.withAlphaComponent(0.12).cgColor

    let footerStack = NSStackView()
    footerStack.translatesAutoresizingMaskIntoConstraints = false
    footerStack.orientation = .vertical
    footerStack.spacing = 12
    footerStack.edgeInsets = NSEdgeInsets(top: 18, left: 18, bottom: 18, right: 18)
    footerCard.addSubview(footerStack)

    statusLabel.font = .systemFont(ofSize: 13, weight: .medium)
    statusLabel.textColor = NSColor.white.withAlphaComponent(0.84)
    statusLabel.maximumNumberOfLines = 3
    statusLabel.lineBreakMode = .byWordWrapping

    activityIndicator.style = .spinning
    activityIndicator.controlSize = .small

    convertButton.bezelStyle = .regularSquare
    convertButton.isBordered = false
    convertButton.wantsLayer = true
    convertButton.layer?.cornerRadius = 16
    convertButton.layer?.backgroundColor = NSColor(calibratedRed: 0.78, green: 0.94, blue: 1.0, alpha: 0.28).cgColor
    convertButton.contentTintColor = .white
    convertButton.font = .systemFont(ofSize: 14, weight: .semibold)
    convertButton.imagePosition = .imageLeading

    let actionRow = NSStackView(views: [activityIndicator, NSView(), convertButton])
    actionRow.orientation = .horizontal
    actionRow.alignment = .centerY
    actionRow.spacing = 12

    footerStack.addArrangedSubview(statusLabel)
    footerStack.addArrangedSubview(actionRow)
    stack.addArrangedSubview(footerCard)

    chooseInputButton.target = self
    chooseInputButton.action = #selector(selectInputFolder)
    chooseOutputButton.target = self
    chooseOutputButton.action = #selector(selectOutputFile)
    convertButton.target = self
    convertButton.action = #selector(runConversion)

    NSLayoutConstraint.activate([
      background.leadingAnchor.constraint(equalTo: view.leadingAnchor),
      background.trailingAnchor.constraint(equalTo: view.trailingAnchor),
      background.topAnchor.constraint(equalTo: view.topAnchor),
      background.bottomAnchor.constraint(equalTo: view.bottomAnchor),

      glow.leadingAnchor.constraint(equalTo: background.leadingAnchor),
      glow.trailingAnchor.constraint(equalTo: background.trailingAnchor),
      glow.topAnchor.constraint(equalTo: background.topAnchor),
      glow.bottomAnchor.constraint(equalTo: background.bottomAnchor),

      card.leadingAnchor.constraint(equalTo: background.leadingAnchor, constant: 28),
      card.trailingAnchor.constraint(equalTo: background.trailingAnchor, constant: -28),
      card.topAnchor.constraint(equalTo: background.topAnchor, constant: 28),
      card.bottomAnchor.constraint(equalTo: background.bottomAnchor, constant: -28),

      stack.leadingAnchor.constraint(equalTo: card.leadingAnchor),
      stack.trailingAnchor.constraint(equalTo: card.trailingAnchor),
      stack.topAnchor.constraint(equalTo: card.topAnchor),
      stack.bottomAnchor.constraint(equalTo: card.bottomAnchor),

      footerStack.leadingAnchor.constraint(equalTo: footerCard.leadingAnchor),
      footerStack.trailingAnchor.constraint(equalTo: footerCard.trailingAnchor),
      footerStack.topAnchor.constraint(equalTo: footerCard.topAnchor),
      footerStack.bottomAnchor.constraint(equalTo: footerCard.bottomAnchor),

      iconView.widthAnchor.constraint(equalToConstant: 72),
      iconView.heightAnchor.constraint(equalToConstant: 72),
    ])
  }

  private func makeInfoCard(title: String, body: String, valueLabel: NSTextField, button: NSButton) -> NSView {
    let card = NSVisualEffectView()
    card.material = .sidebar
    card.blendingMode = .withinWindow
    card.state = .active
    card.wantsLayer = true
    card.layer?.cornerRadius = 24
    card.layer?.borderWidth = 1
    card.layer?.borderColor = NSColor.white.withAlphaComponent(0.12).cgColor

    let titleLabel = NSTextField(labelWithString: title)
    titleLabel.font = .systemFont(ofSize: 16, weight: .semibold)
    titleLabel.textColor = NSColor.white.withAlphaComponent(0.95)

    let bodyLabel = NSTextField(labelWithString: body)
    bodyLabel.font = .systemFont(ofSize: 13, weight: .regular)
    bodyLabel.textColor = NSColor.white.withAlphaComponent(0.72)
    bodyLabel.maximumNumberOfLines = 2
    bodyLabel.lineBreakMode = .byWordWrapping

    valueLabel.font = .monospacedSystemFont(ofSize: 12, weight: .medium)
    valueLabel.textColor = NSColor(calibratedRed: 0.82, green: 0.94, blue: 1.0, alpha: 0.95)
    valueLabel.maximumNumberOfLines = 2
    valueLabel.lineBreakMode = .byTruncatingMiddle

    button.bezelStyle = .rounded
    button.font = .systemFont(ofSize: 13, weight: .semibold)

    let textStack = NSStackView(views: [titleLabel, bodyLabel, valueLabel])
    textStack.orientation = .vertical
    textStack.spacing = 6

    let row = NSStackView(views: [textStack, NSView(), button])
    row.translatesAutoresizingMaskIntoConstraints = false
    row.orientation = .horizontal
    row.alignment = .centerY
    row.spacing = 16
    row.edgeInsets = NSEdgeInsets(top: 18, left: 18, bottom: 18, right: 18)
    card.addSubview(row)

    NSLayoutConstraint.activate([
      row.leadingAnchor.constraint(equalTo: card.leadingAnchor),
      row.trailingAnchor.constraint(equalTo: card.trailingAnchor),
      row.topAnchor.constraint(equalTo: card.topAnchor),
      row.bottomAnchor.constraint(equalTo: card.bottomAnchor),
    ])

    return card
  }

  private func updateUIState() {
    inputValueLabel.stringValue = inputFolderURL?.path ?? "Nenhuma pasta selecionada"
    outputValueLabel.stringValue = outputFileURL?.path ?? "Nenhum arquivo de saída selecionado"
    chooseInputButton.isEnabled = !isConverting
    chooseOutputButton.isEnabled = !isConverting
    convertButton.isEnabled = !isConverting && inputFolderURL != nil && outputFileURL != nil
    convertButton.title = isConverting ? "Gerando…" : "Gerar GIF"

    if isConverting {
      activityIndicator.startAnimation(nil)
    } else {
      activityIndicator.stopAnimation(nil)
    }
  }

  @objc private func selectInputFolder() {
    let panel = NSOpenPanel()
    panel.canChooseFiles = false
    panel.canChooseDirectories = true
    panel.allowsMultipleSelection = false
    panel.prompt = "Escolher pasta"
    panel.message = "Selecione a pasta com os PNGs em ordem."
    if panel.runModal() == .OK, let url = panel.url {
      inputFolderURL = url
      if outputFileURL == nil {
        outputFileURL = url.deletingLastPathComponent().appendingPathComponent(url.lastPathComponent + ".gif")
      }
      statusLabel.stringValue = "Pasta de frames selecionada."
    }
  }

  @objc private func selectOutputFile() {
    let panel = NSSavePanel()
    panel.allowedContentTypes = []
    panel.nameFieldStringValue = (inputFolderURL?.lastPathComponent ?? "animacao") + ".gif"
    panel.prompt = "Salvar GIF"
    panel.message = "Escolha onde o GIF final será salvo."
    if panel.runModal() == .OK, let url = panel.url {
      outputFileURL = url.pathExtension.lowercased() == "gif" ? url : url.appendingPathExtension("gif")
      statusLabel.stringValue = "Destino do GIF definido."
    }
  }

  @objc private func runConversion() {
    guard !isConverting, let inputURL = inputFolderURL, let outputURL = outputFileURL else {
      return
    }

    guard let converterPath = Bundle.main.path(forResource: "convert-png-frames-to-gif", ofType: "sh") else {
      presentAlert(title: "Conversor não encontrado", message: "O script interno do app não foi encontrado.")
      return
    }

    isConverting = true
    statusLabel.stringValue = "Gerando GIF em 60 FPS com a configuração de qualidade atual…"

    DispatchQueue.global(qos: .userInitiated).async {
      let process = Process()
      process.executableURL = URL(fileURLWithPath: "/bin/zsh")
      process.arguments = [converterPath, inputURL.path, outputURL.path]

      let outputPipe = Pipe()
      let errorPipe = Pipe()
      process.standardOutput = outputPipe
      process.standardError = errorPipe

      do {
        try process.run()
        process.waitUntilExit()
        let stderr = String(data: errorPipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
        DispatchQueue.main.async {
          self.isConverting = false
          if process.terminationStatus == 0 {
            self.statusLabel.stringValue = "GIF criado com sucesso."
            self.presentAlert(title: "Concluído", message: "O GIF foi criado com sucesso.")
          } else {
            self.statusLabel.stringValue = "Falha ao criar GIF."
            self.presentAlert(title: "Falha ao criar GIF", message: stderr.isEmpty ? "A conversão falhou." : stderr)
          }
        }
      } catch {
        DispatchQueue.main.async {
          self.isConverting = false
          self.statusLabel.stringValue = "Falha ao iniciar a conversão."
          self.presentAlert(title: "Erro", message: error.localizedDescription)
        }
      }
    }
  }

  private func presentAlert(title: String, message: String) {
    let alert = NSAlert()
    alert.messageText = title
    alert.informativeText = message
    alert.alertStyle = .informational
    alert.runModal()
  }
}

final class GlowView: NSView {
  override init(frame frameRect: NSRect) {
    super.init(frame: frameRect)
    wantsLayer = true
  }

  required init?(coder: NSCoder) {
    nil
  }

  override func draw(_ dirtyRect: NSRect) {
    super.draw(dirtyRect)
    guard let ctx = NSGraphicsContext.current?.cgContext else { return }
    let bounds = self.bounds

    ctx.setFillColor(NSColor(calibratedRed: 0.05, green: 0.07, blue: 0.12, alpha: 1).cgColor)
    ctx.fill(bounds)

    drawOrb(
      in: ctx,
      rect: NSRect(x: bounds.maxX - 260, y: bounds.maxY - 240, width: 220, height: 220),
      colors: [
        NSColor(calibratedRed: 0.60, green: 0.88, blue: 1.00, alpha: 0.78).cgColor,
        NSColor(calibratedRed: 0.46, green: 0.68, blue: 1.00, alpha: 0.16).cgColor
      ]
    )
    drawOrb(
      in: ctx,
      rect: NSRect(x: 32, y: 28, width: 180, height: 180),
      colors: [
        NSColor(calibratedRed: 1.00, green: 0.78, blue: 0.92, alpha: 0.52).cgColor,
        NSColor(calibratedRed: 0.68, green: 0.92, blue: 1.00, alpha: 0.10).cgColor
      ]
    )
  }

  private func drawOrb(in ctx: CGContext, rect: NSRect, colors: [CGColor]) {
    ctx.saveGState()
    let path = CGPath(ellipseIn: rect, transform: nil)
    ctx.addPath(path)
    ctx.clip()
    let colorSpace = CGColorSpaceCreateDeviceRGB()
    let locations: [CGFloat] = [0, 1]
    let gradient = CGGradient(colorsSpace: colorSpace, colors: colors as CFArray, locations: locations)!
    ctx.drawRadialGradient(
      gradient,
      startCenter: CGPoint(x: rect.midX - rect.width * 0.15, y: rect.midY + rect.height * 0.12),
      startRadius: 10,
      endCenter: CGPoint(x: rect.midX, y: rect.midY),
      endRadius: rect.width * 0.62,
      options: [.drawsAfterEndLocation]
    )
    ctx.setStrokeColor(NSColor.white.withAlphaComponent(0.24).cgColor)
    ctx.setLineWidth(2)
    ctx.addPath(path)
    ctx.strokePath()
    ctx.restoreGState()
  }
}
