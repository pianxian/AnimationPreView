import Cocoa
import OSLog

final class NativePAGPreviewView: NSView {
    private let logger = Logger(subsystem: "com.bandian.animationpreview", category: "NativePAGPreview")

    private let rootStackView = NSStackView()
    private let titleLabel = NSTextField(labelWithString: "")
    private let subtitleLabel = NSTextField(labelWithString: QuickLookStrings.pagSubtitle)
    private let metricSizeLabel = NativePAGPreviewView.makeMetricLabel(
        text: "\(QuickLookStrings.size): \(QuickLookStrings.parsing)"
    )
    private let metricFPSLabel = NativePAGPreviewView.makeMetricLabel(
        text: "\(QuickLookStrings.frameRate): \(QuickLookStrings.parsing)"
    )
    private let metricMemoryLabel = NativePAGPreviewView.makeMetricLabel(
        text: "\(QuickLookStrings.estimatedMemory): \(QuickLookStrings.parsing)"
    )
    private let metaLabel = NativePAGPreviewView.makeFooterLabel(text: QuickLookStrings.parsing)
    private let progressLabel = NativePAGPreviewView.makeFooterLabel(text: "0%")
    private let metricsRow = NSStackView()
    private let footerRow = NSStackView()
    private let stageView = NSView()

    private var fallbackErrorLabel: NSTextField?
    private var pagViewContainer: NSView?
    private var rootLeadingConstraint: NSLayoutConstraint?
    private var rootTrailingConstraint: NSLayoutConstraint?
    private var rootTopConstraint: NSLayoutConstraint?
    private var rootBottomConstraint: NSLayoutConstraint?
    private var stageMinHeightConstraint: NSLayoutConstraint?

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        layer?.backgroundColor = NSColor.black.cgColor
        configureLayout()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layout() {
        super.layout()
        updateLayoutForCurrentBounds()
    }

    func configure(fileURL: URL) {
        titleLabel.stringValue = fileURL.lastPathComponent
        progressLabel.stringValue = QuickLookStrings.parsing
        metaLabel.stringValue = QuickLookStrings.parsing
        resetMetrics()
        logger.notice("Configuring native PAG preview for \(fileURL.lastPathComponent, privacy: .public)")

        #if canImport(libpag)
        renderWithNativePAG(fileURL: fileURL)
        #else
        showError(QuickLookStrings.nativePAGUnavailable)
        #endif
    }

    private func configureLayout() {
        rootStackView.orientation = .vertical
        rootStackView.spacing = 18
        rootStackView.translatesAutoresizingMaskIntoConstraints = false
        addSubview(rootStackView)

        rootLeadingConstraint = rootStackView.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 28)
        rootTrailingConstraint = rootStackView.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -28)
        rootTopConstraint = rootStackView.topAnchor.constraint(equalTo: topAnchor, constant: 22)
        rootBottomConstraint = rootStackView.bottomAnchor.constraint(lessThanOrEqualTo: bottomAnchor, constant: -24)
        // Quick Look briefly hosts extension views at 0x0 before assigning the real preview size.
        // Keeping these as high-priority avoids startup constraint noise while preserving margins.
        [rootLeadingConstraint, rootTrailingConstraint, rootTopConstraint, rootBottomConstraint].forEach {
            $0?.priority = .defaultHigh
        }
        NSLayoutConstraint.activate([
            rootLeadingConstraint,
            rootTrailingConstraint,
            rootTopConstraint,
            rootBottomConstraint
        ].compactMap { $0 })

        titleLabel.textColor = .white
        titleLabel.lineBreakMode = .byTruncatingTail
        titleLabel.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)

        subtitleLabel.textColor = NSColor.white.withAlphaComponent(0.72)
        subtitleLabel.lineBreakMode = .byTruncatingTail
        subtitleLabel.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)

        metricsRow.orientation = .horizontal
        metricsRow.alignment = .leading
        metricsRow.spacing = 10
        metricsRow.distribution = .fillProportionally
        metricsRow.addArrangedSubview(metricSizeLabel)
        metricsRow.addArrangedSubview(metricFPSLabel)
        metricsRow.addArrangedSubview(metricMemoryLabel)

        stageView.translatesAutoresizingMaskIntoConstraints = false
        stageView.wantsLayer = true
        stageView.layer?.backgroundColor = NSColor.white.withAlphaComponent(0.06).cgColor
        stageView.layer?.cornerRadius = 24
        stageView.layer?.borderWidth = 1
        stageView.layer?.borderColor = NSColor.white.withAlphaComponent(0.08).cgColor

        let stageWrap = NSView()
        stageWrap.translatesAutoresizingMaskIntoConstraints = false
        stageWrap.addSubview(stageView)
        stageMinHeightConstraint = stageWrap.heightAnchor.constraint(greaterThanOrEqualToConstant: 280)
        stageMinHeightConstraint?.priority = .defaultHigh
        NSLayoutConstraint.activate([
            stageMinHeightConstraint,
            stageView.leadingAnchor.constraint(equalTo: stageWrap.leadingAnchor),
            stageView.trailingAnchor.constraint(equalTo: stageWrap.trailingAnchor),
            stageView.topAnchor.constraint(equalTo: stageWrap.topAnchor),
            stageView.bottomAnchor.constraint(equalTo: stageWrap.bottomAnchor)
        ].compactMap { $0 })

        let footerSpacer = NSView()
        footerSpacer.setContentHuggingPriority(.defaultLow, for: .horizontal)
        footerSpacer.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)

        footerRow.addArrangedSubview(metaLabel)
        footerRow.addArrangedSubview(footerSpacer)
        footerRow.addArrangedSubview(progressLabel)
        footerRow.orientation = .horizontal
        footerRow.alignment = .centerY
        footerRow.distribution = .fill
        footerRow.spacing = 12

        rootStackView.addArrangedSubview(titleLabel)
        rootStackView.addArrangedSubview(subtitleLabel)
        rootStackView.addArrangedSubview(metricsRow)
        rootStackView.addArrangedSubview(stageWrap)
        rootStackView.addArrangedSubview(footerRow)
        updateLayoutForCurrentBounds()
    }

    private static func makeMetricLabel(text: String) -> NSTextField {
        let label = NSTextField(labelWithString: text)
        label.font = FontUtility.metricFont(isCompact: false)
        label.textColor = NSColor.systemRed
        label.drawsBackground = true
        label.backgroundColor = NSColor.systemRed.withAlphaComponent(0.12)
        label.isBordered = false
        label.lineBreakMode = .byClipping
        label.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        return label
    }

    private static func makeFooterLabel(text: String) -> NSTextField {
        let label = NSTextField(labelWithString: text)
        label.font = FontUtility.captionFont(isCompact: false)
        label.textColor = NSColor.white.withAlphaComponent(0.8)
        label.lineBreakMode = .byTruncatingTail
        label.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        return label
    }

    private func showError(_ message: String) {
        metaLabel.stringValue = QuickLookStrings.previewFailed
        progressLabel.stringValue = message
        logger.error("Native PAG error: \(message, privacy: .public)")
        pagViewContainer?.removeFromSuperview()
        pagViewContainer = nil

        fallbackErrorLabel?.removeFromSuperview()
        let label = NSTextField(wrappingLabelWithString: message)
        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = FontUtility.bodyFont(isCompact: false)
        label.textColor = NSColor.systemRed
        label.maximumNumberOfLines = 0
        stageView.addSubview(label)
        NSLayoutConstraint.activate([
            label.centerXAnchor.constraint(equalTo: stageView.centerXAnchor),
            label.centerYAnchor.constraint(equalTo: stageView.centerYAnchor),
            label.leadingAnchor.constraint(greaterThanOrEqualTo: stageView.leadingAnchor, constant: 20),
            label.trailingAnchor.constraint(lessThanOrEqualTo: stageView.trailingAnchor, constant: -20)
        ])
        fallbackErrorLabel = label
    }

    private func resetMetrics() {
        metricSizeLabel.stringValue = "\(QuickLookStrings.size): \(QuickLookStrings.parsing)"
        metricFPSLabel.stringValue = "\(QuickLookStrings.frameRate): \(QuickLookStrings.parsing)"
        metricMemoryLabel.stringValue = "\(QuickLookStrings.estimatedMemory): \(QuickLookStrings.parsing)"
    }

    private func updateLayoutForCurrentBounds() {
        let isCompact = bounds.width < 430 || bounds.height < 430

        rootLeadingConstraint?.constant = isCompact ? 16 : 28
        rootTrailingConstraint?.constant = isCompact ? -16 : -28
        rootTopConstraint?.constant = isCompact ? 16 : 22
        rootBottomConstraint?.constant = isCompact ? -16 : -24
        rootStackView.spacing = isCompact ? 12 : 18

        stageMinHeightConstraint?.constant = isCompact ? 190 : 280
        metricsRow.orientation = isCompact ? .vertical : .horizontal
        metricsRow.spacing = isCompact ? 8 : 10
        footerRow.orientation = isCompact ? .vertical : .horizontal
        footerRow.alignment = isCompact ? .leading : .centerY

        titleLabel.font = FontUtility.titleFont(isCompact: isCompact)
        subtitleLabel.font = FontUtility.bodyFont(isCompact: isCompact)

        [metricSizeLabel, metricFPSLabel, metricMemoryLabel].forEach {
            $0.font = FontUtility.metricFont(isCompact: isCompact)
        }

        [metaLabel, progressLabel].forEach {
            $0.font = FontUtility.captionFont(isCompact: isCompact)
        }
    }
}

#if canImport(libpag)
import libpag

extension NativePAGPreviewView: PAGViewListener {
    private func renderWithNativePAG(fileURL: URL) {
        fallbackErrorLabel?.removeFromSuperview()
        pagViewContainer?.removeFromSuperview()
        pagViewContainer = nil
        layoutSubtreeIfNeeded()

        guard let pagFile = PAGFile.load(fileURL.path) else {
            showError(QuickLookStrings.pagParseFailed)
            return
        }

        let pagView = PAGView(frame: stageView.bounds)
        pagView.translatesAutoresizingMaskIntoConstraints = false
        pagView.setComposition(pagFile)
        pagView.setRepeatCount(0)
        pagView.setScaleMode(PAGScaleMode(rawValue: 2))
        pagView.setCacheEnabled(true)
        pagView.setMaxFrameRate(Float(pagFile.frameRate()))
        pagView.add(self)

        stageView.addSubview(pagView)
        NSLayoutConstraint.activate([
            pagView.leadingAnchor.constraint(equalTo: stageView.leadingAnchor),
            pagView.trailingAnchor.constraint(equalTo: stageView.trailingAnchor),
            pagView.topAnchor.constraint(equalTo: stageView.topAnchor),
            pagView.bottomAnchor.constraint(equalTo: stageView.bottomAnchor)
        ])
        pagViewContainer = pagView

        let width = Int(pagFile.width())
        let height = Int(pagFile.height())
        let durationMicroseconds = pagFile.duration()
        let frameRate = Double(pagFile.frameRate())
        let frames = frameRate > 0 && durationMicroseconds > 0
            ? Int((Double(durationMicroseconds) / 1_000_000.0) * frameRate)
            : 0
        let payloadBytes = (try? Data(contentsOf: fileURL).count) ?? 0
        let estimatedRuntimeBytes = PreviewMemoryEstimator.estimatePAGBytes(
            width: width,
            height: height,
            graphicsMemoryBytes: 0,
            payloadBytes: payloadBytes,
            hasVideo: pagFile.numVideos() > 0
        )

        metricSizeLabel.stringValue = "\(QuickLookStrings.size): \(width)×\(height)"
        metricFPSLabel.stringValue = "\(QuickLookStrings.frameRate): \(Int(frameRate.rounded())) FPS / \(frames) \(QuickLookStrings.frames)"
        metricMemoryLabel.stringValue = "\(QuickLookStrings.estimatedMemory): \(formatBytes(estimatedRuntimeBytes))"
        metaLabel.stringValue = "\(width)×\(height) · \(Int(frameRate.rounded())) FPS · \(frames) \(QuickLookStrings.frames)"
        progressLabel.stringValue = QuickLookStrings.playing

        logger.notice("Native PAG loaded: \(width, privacy: .public)x\(height, privacy: .public) @ \(Int(frameRate.rounded()), privacy: .public)fps")
        stageView.layoutSubtreeIfNeeded()
        _ = pagView.flush()
        pagView.play()
    }

    func onAnimationStart(_ pagView: PAGView!) {
        logger.notice("Native PAG animation started")
    }

    func onAnimationUpdate(_ pagView: PAGView!) {
        progressLabel.stringValue = QuickLookStrings.playing
    }

    func onAnimationEnd(_ pagView: PAGView!) {
        progressLabel.stringValue = "100%"
        logger.notice("Native PAG animation ended")
    }

    private func formatBytes(_ bytes: Int) -> String {
        let units = ["B", "KB", "MB", "GB"]
        var value = Double(bytes)
        var unitIndex = 0
        while value >= 1024, unitIndex < units.count - 1 {
            value /= 1024
            unitIndex += 1
        }
        let precision = value >= 10 || unitIndex == 0 ? 0 : 1
        return String(format: "%.\(precision)f %@", value, units[unitIndex])
    }
}
#endif
