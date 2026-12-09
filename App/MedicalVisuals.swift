import SwiftUI

// MARK: - Native Clinical ECG Strip Renderer (16 Waveforms + Exact ECGPaperScale + Live Monitor + Digital Caliper)

struct ECGStripView: View {
    let preset: ECGPreset
    var title: String? = nil
    var caption: String? = nil
    var showLabelBadge: Bool = true
    var enableCaliper: Bool = false

    @State private var isLiveMonitor = false
    @State private var caliperActive = false
    @State private var leftHandle: CGFloat = 0.28
    @State private var rightHandle: CGFloat = 0.50
    @State private var draggingLeft: Bool? = nil

    private let liveTraceSeconds: Double = ECGPaperScale.traceWidth / ECGPaperScale.speed

    private var measuredMs: Int {
        ECGPaperScale.caliperMilliseconds(between: Double(leftHandle), and: Double(rightHandle))
    }

    private var measuredBPM: Int {
        guard measuredMs > 0 else { return 0 }
        return Int(round(60_000.0 / Double(measuredMs)))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            // Full-width title row (prevents truncation on iPhone screens)
            HStack(alignment: .center, spacing: 6) {
                Image(systemName: "waveform.path.ecg")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(isLiveMonitor ? Theme.emerald : Theme.crimson)
                Text(title ?? "EKG-Streifen (Ableitung II)")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }

            // Compact Controls Row (Live-Monitor + Caliper + Speed)
            HStack(spacing: 8) {
                Button {
                    Haptics.light()
                    withAnimation(.easeInOut(duration: 0.2)) {
                        isLiveMonitor.toggle()
                        if isLiveMonitor { caliperActive = false }
                    }
                } label: {
                    HStack(spacing: 4) {
                        Circle()
                            .fill(isLiveMonitor ? Color(hex: 0x4ADE80) : Theme.emerald)
                            .frame(width: 6, height: 6)
                        Text(isLiveMonitor ? "Papier-EKG" : "Live-Monitor")
                    }
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(isLiveMonitor ? .white : Theme.emerald)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .background(
                        Capsule().fill(isLiveMonitor ? Color(hex: 0x0F172A) : Theme.emeraldTint)
                    )
                }
                .buttonStyle(.plain)

                if enableCaliper && !isLiveMonitor {
                    Button {
                        Haptics.light()
                        withAnimation(.easeInOut(duration: 0.2)) {
                            caliperActive.toggle()
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "ruler")
                            Text(caliperActive ? "Lineal aus" : "Ausmessen")
                        }
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(caliperActive ? .white : Theme.cobalt)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                        .background(
                            Capsule().fill(caliperActive ? Theme.cobalt : Theme.cobaltTint)
                        )
                    }
                    .buttonStyle(.plain)
                }

                Spacer(minLength: 4)

                Text(preset.paperSpeedLabel)
                    .font(.caption2.monospaced())
                    .foregroundStyle(Theme.textMuted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }

            // Main Waveform Surface (Exact-Scale Paper or Live ICU Monitor)
            if isLiveMonitor {
                liveMonitorSurface
            } else {
                paperStripSurface
            }

            // Single-line Caliper Measurement Readout
            if caliperActive && !isLiveMonitor {
                HStack(spacing: 8) {
                    Label("Δt: \(measuredMs) ms", systemImage: "timer")
                        .font(.caption.weight(.bold).monospacedDigit())
                        .foregroundStyle(Theme.cobalt)
                        .lineLimit(1)
                    Text("·")
                        .foregroundStyle(Theme.textMuted)
                    Label(measuredMs >= 200 ? "R-R ≈ \(measuredBPM)/min" : "Intervall", systemImage: "heart")
                        .font(.caption.weight(.semibold).monospacedDigit())
                        .foregroundStyle(Theme.textPrimary)
                        .lineLimit(1)
                    Spacer(minLength: 0)
                }
                .minimumScaleFactor(0.82)
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .background(Theme.cobaltTint, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            }

            if let caption, !caption.isEmpty {
                Text(caption)
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Theme.surfaceElevated)
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(Theme.border, lineWidth: 1)
                )
        )
    }

    // MARK: - Paper ECG Strip Surface (Exact ECGPaperScale 25 mm/s & 10 mm/mV)

    private var paperStripSurface: some View {
        ZStack(alignment: .topTrailing) {
            GeometryReader { geo in
                ZStack {
                    Canvas { context, size in
                        guard ECGPaperScale.canDraw(width: Double(size.width), height: Double(size.height)) else { return }
                        let scale = ECGPaperScale(displayWidth: Double(size.width))
                        drawECGGrid(context: &context, size: size, scale: scale)
                        drawECGTrace(context: &context, size: size, scale: scale)
                    }

                    if caliperActive, ECGPaperScale.canDraw(width: Double(geo.size.width), height: Double(geo.size.height)) {
                        caliperOverlay(in: geo.size)
                    }
                }
            }
            .frame(maxWidth: 450)
            .frame(height: 134)
            .background(Color(hex: 0xFFF7F7))
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(Color(hex: 0xE8B4B8), lineWidth: 1)
            )

            if showLabelBadge {
                Text(preset.label)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(Color(hex: 0x1E293B))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(.ultraThinMaterial, in: Capsule())
                    .padding(8)
            }
        }
    }

    // MARK: - Live Animated Bedside Monitor Surface (iOS 16+ TimelineView)

    private var liveMonitorSurface: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 45.0)) { timeline in
            let elapsed = timeline.date.timeIntervalSinceReferenceDate
            let sweepPos = ECGPaperScale.sweepPosition(at: elapsed)

            ZStack(alignment: .topLeading) {
                Canvas { context, size in
                    guard ECGPaperScale.canDraw(width: Double(size.width), height: Double(size.height)) else { return }
                    drawMonitorGrid(context: &context, size: size)
                    drawLiveMonitorTrace(context: &context, size: size, preset: preset, elapsed: elapsed, sweepPos: sweepPos)
                }

                HStack {
                    HStack(spacing: 5) {
                        Circle()
                            .fill(Color(hex: 0x22C55E))
                            .frame(width: 6, height: 6)
                        Text("EKG · LIVE")
                            .font(.caption2.weight(.bold).monospaced())
                            .foregroundStyle(Color(hex: 0x4ADE80))
                    }
                    Spacer()
                    if showLabelBadge {
                        HStack(spacing: 4) {
                            Image(systemName: "heart.fill")
                                .font(.caption2)
                                .foregroundStyle(Color(hex: 0x4ADE80))
                            Text("\(preset.bpmEstimate)")
                                .font(.system(size: 16, weight: .bold, design: .rounded).monospacedDigit())
                                .foregroundStyle(Color(hex: 0x4ADE80))
                            Text("/min")
                                .font(.caption2.monospaced())
                                .foregroundStyle(Color(hex: 0x86EFAC))
                        }
                    } else {
                        Text("25 mm/s")
                            .font(.caption2.monospaced())
                            .foregroundStyle(Color(hex: 0x64748B))
                    }
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
            }
            .frame(maxWidth: 450)
            .frame(height: 142)
            .background(Color(hex: 0x071118))
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(Color(hex: 0x1E293B), lineWidth: 1.2)
            )
        }
    }

    private func drawMonitorGrid(context: inout GraphicsContext, size: CGSize) {
        let step = CGFloat(ECGPaperScale(displayWidth: Double(size.width)).pointsPerMillimetre * 5)
        guard step >= 1 else { return }
        var grid = Path()
        var x: CGFloat = step
        while x < size.width {
            grid.move(to: CGPoint(x: x, y: 0))
            grid.addLine(to: CGPoint(x: x, y: size.height))
            x += step
        }
        var y: CGFloat = step
        while y < size.height {
            grid.move(to: CGPoint(x: 0, y: y))
            grid.addLine(to: CGPoint(x: size.width, y: y))
            y += step
        }
        context.stroke(grid, with: .color(Color(hex: 0x22C55E, alpha: 0.10)), lineWidth: 0.6)
    }

    private func drawLiveMonitorTrace(context: inout GraphicsContext, size: CGSize, preset: ECGPreset, elapsed: Double, sweepPos: Double) {
        let baseline = size.height * 0.62
        let amp = CGFloat(ECGPaperScale(displayWidth: Double(size.width)).pointsPerMillimetre * ECGPaperScale.millimetresPerMillivolt)
        let steps = Int(max(260, size.width * 1.4))
        let eraseGap = 0.065
        let duration = ECGPaperScale.sweepDuration
        let sweepStart = elapsed - sweepPos * duration

        var trailPath = Path()
        var freshPath = Path()
        var trailStarted = false
        var freshStarted = false
        var headPoint = CGPoint(x: CGFloat(sweepPos) * size.width, y: baseline)

        for i in 0...steps {
            let frac = Double(i) / Double(steps)
            let x = CGFloat(frac) * size.width

            let ahead = (frac - sweepPos + 1.0).truncatingRemainder(dividingBy: 1.0)
            if ahead > 0.002 && ahead < eraseGap {
                trailStarted = false
                freshStarted = false
                continue
            }

            let isFresh = frac <= sweepPos
            let sampleSec = sweepStart + (isFresh ? frac : frac - 1) * duration
            let signal = sampleECG(preset: preset, seconds: sampleSec)
            let y = baseline - CGFloat(signal) * amp
            let pt = CGPoint(x: x, y: y)

            if isFresh {
                if !freshStarted {
                    freshPath.move(to: pt)
                    freshStarted = true
                } else {
                    freshPath.addLine(to: pt)
                }
                headPoint = pt
            } else {
                if !trailStarted {
                    trailPath.move(to: pt)
                    trailStarted = true
                } else {
                    trailPath.addLine(to: pt)
                }
            }
        }

        context.stroke(
            trailPath,
            with: .color(Color(hex: 0x22C55E, alpha: 0.55)),
            style: StrokeStyle(lineWidth: 1.8, lineCap: .round, lineJoin: .round)
        )
        context.stroke(
            freshPath,
            with: .color(Color(hex: 0x4ADE80, alpha: 0.28)),
            style: StrokeStyle(lineWidth: 4.5, lineCap: .round, lineJoin: .round)
        )
        context.stroke(
            freshPath,
            with: .color(Color(hex: 0x4ADE80)),
            style: StrokeStyle(lineWidth: 2.0, lineCap: .round, lineJoin: .round)
        )

        let haloRect = CGRect(x: headPoint.x - 6, y: headPoint.y - 6, width: 12, height: 12)
        context.fill(Path(ellipseIn: haloRect), with: .color(Color(hex: 0x86EFAC, alpha: 0.35)))
        let dotRect = CGRect(x: headPoint.x - 2.6, y: headPoint.y - 2.6, width: 5.2, height: 5.2)
        context.fill(Path(ellipseIn: dotRect), with: .color(.white))
    }

    // MARK: - Interactive Digital ECG Caliper Overlay

    private func caliperOverlay(in size: CGSize) -> some View {
        let minFrac = CGFloat(ECGPaperScale.calibrationWidth / ECGPaperScale.totalWidth)
        let x1 = leftHandle * size.width
        let x2 = rightHandle * size.width
        let lowX = min(x1, x2)
        let highX = max(x1, x2)

        return ZStack(alignment: .topLeading) {
            Rectangle()
                .fill(Color(hex: 0x2563EB, alpha: 0.14))
                .frame(width: max(1, highX - lowX), height: size.height)
                .offset(x: lowX)

            caliperCursor(x: x1, height: size.height, isActive: draggingLeft == true)
            caliperCursor(x: x2, height: size.height, isActive: draggingLeft == false)
        }
        .frame(width: size.width, height: size.height)
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { value in
                    let raw = value.location.x / max(1, size.width)
                    let clamped = min(0.98, max(minFrac, raw))
                    if draggingLeft == nil {
                        let distLeft = abs(clamped - leftHandle)
                        let distRight = abs(clamped - rightHandle)
                        draggingLeft = distLeft <= distRight
                    }
                    if draggingLeft == true {
                        leftHandle = clamped
                    } else {
                        rightHandle = clamped
                    }
                }
                .onEnded { _ in
                    draggingLeft = nil
                }
        )
    }

    private func caliperCursor(x: CGFloat, height: CGFloat, isActive: Bool) -> some View {
        ZStack(alignment: .bottom) {
            Rectangle()
                .fill(Color(hex: 0x2563EB))
                .frame(width: isActive ? 2.5 : 2, height: height)
            Circle()
                .fill(Color(hex: 0x2563EB))
                .frame(width: isActive ? 25 : 22, height: isActive ? 25 : 22)
                .overlay(
                    Image(systemName: "arrow.left.and.right")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(.white)
                )
                .shadow(color: Color.black.opacity(0.22), radius: 3, x: 0, y: 1)
                .padding(.bottom, 5)
        }
        .frame(width: 28, height: height)
        .offset(x: x - 14)
    }

    // MARK: - Grid & Trace Rendering

    private func drawECGGrid(context: inout GraphicsContext, size: CGSize, scale: ECGPaperScale) {
        let smallStep = CGFloat(scale.pointsPerMillimetre)
        guard smallStep >= 1 else { return }
        let majorEvery = 5

        var minorPath = Path()
        var majorPath = Path()

        var xIndex = 0
        var x: CGFloat = 0
        while x <= size.width {
            if xIndex % majorEvery == 0 {
                majorPath.move(to: CGPoint(x: x, y: 0))
                majorPath.addLine(to: CGPoint(x: x, y: size.height))
            } else {
                minorPath.move(to: CGPoint(x: x, y: 0))
                minorPath.addLine(to: CGPoint(x: x, y: size.height))
            }
            x += smallStep
            xIndex += 1
        }

        var yIndex = 0
        var y: CGFloat = 0
        while y <= size.height {
            if yIndex % majorEvery == 0 {
                majorPath.move(to: CGPoint(x: 0, y: y))
                majorPath.addLine(to: CGPoint(x: size.width, y: y))
            } else {
                minorPath.move(to: CGPoint(x: 0, y: y))
                minorPath.addLine(to: CGPoint(x: size.width, y: y))
            }
            y += smallStep
            yIndex += 1
        }

        context.stroke(minorPath, with: .color(Color(hex: 0xF4C2C7, alpha: 0.55)), lineWidth: 0.5)
        context.stroke(majorPath, with: .color(Color(hex: 0xE28E96, alpha: 0.72)), lineWidth: 0.9)
    }

    private func drawECGTrace(context: inout GraphicsContext, size: CGSize, scale: ECGPaperScale) {
        let grid = CGFloat(scale.pointsPerMillimetre)
        let baseline = size.height * 0.58
        let pointsPerMillivolt = CGFloat(ECGPaperScale.millimetresPerMillivolt) * grid

        // The 1 mV calibration pulse is ten boxes high and five boxes wide.
        var path = Path()
        path.move(to: CGPoint(x: 0, y: baseline))
        path.addLine(to: CGPoint(x: grid, y: baseline))
        path.addLine(to: CGPoint(x: grid, y: baseline - pointsPerMillivolt))
        path.addLine(to: CGPoint(x: 6 * grid, y: baseline - pointsPerMillivolt))
        path.addLine(to: CGPoint(x: 6 * grid, y: baseline))

        let steps = Int(max(320, size.width * 1.8))
        for i in 0...steps {
            let fraction = Double(i) / Double(steps)
            let mm = ECGPaperScale.calibrationWidth + fraction * ECGPaperScale.traceWidth
            let signal = sampleECG(preset: preset, seconds: scale.traceTime(at: mm))
            let x = CGFloat(mm) * grid
            let y = baseline - CGFloat(signal) * pointsPerMillivolt
            path.addLine(to: CGPoint(x: x, y: y))
        }

        context.stroke(
            path,
            with: .color(Color(hex: 0x0F172A)),
            style: StrokeStyle(lineWidth: 1.75, lineCap: .round, lineJoin: .round)
        )
    }

    private func gauss(_ x: Double, _ mu: Double, _ sigma: Double) -> Double {
        let z = (x - mu) / sigma
        return exp(-0.5 * z * z)
    }

    private func sampleECG(preset: ECGPreset, seconds: Double) -> Double {
        let wrappedSec = seconds.truncatingRemainder(dividingBy: liveTraceSeconds)

        switch preset {
        case .sinus:
            let cycle = 0.83
            let u = seconds.truncatingRemainder(dividingBy: cycle) / cycle
            return sinusBeat(u: u)

        case .brady:
            let cycle = 1.36
            let u = seconds.truncatingRemainder(dividingBy: cycle) / cycle
            return sinusBeat(u: u)

        case .svt:
            let cycle = 0.34
            let u = seconds.truncatingRemainder(dividingBy: cycle) / cycle
            var v = 0.0
            v -= 0.12 * gauss(u, 0.30, 0.020)
            v += 1.05 * gauss(u, 0.35, 0.022)
            v -= 0.25 * gauss(u, 0.41, 0.022)
            v += 0.22 * gauss(u, 0.68, 0.085)
            return v

        case .afib:
            let beatCenters = [0.24, 0.66, 1.28, 1.72, 2.09, 2.74, 3.16, 3.58]
            var v = 0.038 * sin(seconds * 38.0) + 0.025 * sin(seconds * 53.0 + 1.1)
            for c in beatCenters {
                let d = wrappedSec - c
                v -= 0.10 * gauss(d, -0.025, 0.010)
                v += 1.02 * gauss(d, 0.0, 0.012)
                v -= 0.22 * gauss(d, 0.028, 0.012)
                v += 0.20 * gauss(d, 0.16, 0.042)
            }
            return v

        case .aflutter:
            let fPeriod = 0.20
            let fPhase = seconds.truncatingRemainder(dividingBy: fPeriod) / fPeriod
            let saw = (fPhase < 0.72)
                ? (0.16 - 0.36 * (fPhase / 0.72))
                : (-0.20 + 0.36 * ((fPhase - 0.72) / 0.28))

            let qrsCycle = 0.60
            let u = seconds.truncatingRemainder(dividingBy: qrsCycle) / qrsCycle
            var v = saw
            v -= 0.12 * gauss(u, 0.31, 0.014)
            v += 1.04 * gauss(u, 0.35, 0.016)
            v -= 0.24 * gauss(u, 0.39, 0.016)
            return v

        case .stemi:
            let cycle = 0.64
            let u = seconds.truncatingRemainder(dividingBy: cycle) / cycle
            var v = 0.0
            v += 0.13 * gauss(u, 0.16, 0.032)
            v -= 0.18 * gauss(u, 0.31, 0.012)
            v += 0.92 * gauss(u, 0.35, 0.015)
            v += 0.46 * gauss(u, 0.47, 0.075)
            v += 0.34 * gauss(u, 0.59, 0.068)
            return v

        case .pericarditis:
            let cycle = 0.72
            let u = seconds.truncatingRemainder(dividingBy: cycle) / cycle
            var v = 0.0
            v += 0.14 * gauss(u, 0.16, 0.028)
            v -= 0.09 * gauss(u, 0.25, 0.032)
            v -= 0.08 * gauss(u, 0.32, 0.009)
            v += 0.96 * gauss(u, 0.35, 0.013)
            v += 0.22 * gauss(u, 0.42, 0.045)
            v += 0.16 * gauss(u, 0.49, 0.045)
            v += 0.42 * gauss(u, 0.61, 0.055)
            return v

        case .lbbb:
            let cycle = 0.80
            let u = seconds.truncatingRemainder(dividingBy: cycle) / cycle
            var v = 0.0
            v += 0.14 * gauss(u, 0.16, 0.030)
            v += 0.76 * gauss(u, 0.34, 0.022)
            v += 0.86 * gauss(u, 0.41, 0.024)
            v -= 0.22 * gauss(u, 0.54, 0.055)
            v -= 0.34 * gauss(u, 0.66, 0.060)
            return v

        case .rbbb:
            let cycle = 0.78
            let u = seconds.truncatingRemainder(dividingBy: cycle) / cycle
            var v = 0.0
            v += 0.14 * gauss(u, 0.16, 0.028)
            v += 0.42 * gauss(u, 0.32, 0.014)
            v -= 0.36 * gauss(u, 0.36, 0.016)
            v += 0.98 * gauss(u, 0.42, 0.022)
            v -= 0.32 * gauss(u, 0.62, 0.055)
            return v

        case .avblock2m1:
            let pTimes = [0.22, 1.04, 1.86, 2.68, 3.45]
            let pqDelays: [Double?] = [0.16, 0.27, 0.39, nil, 0.16]
            var v = 0.0
            for (idx, pTime) in pTimes.enumerated() {
                v += 0.15 * gauss(wrappedSec - pTime, 0.0, 0.024)
                if let pq = pqDelays[idx] {
                    let qrsTime = pTime + pq
                    let d = wrappedSec - qrsTime
                    v -= 0.10 * gauss(d, -0.024, 0.008)
                    v += 1.02 * gauss(d, 0.0, 0.011)
                    v -= 0.22 * gauss(d, 0.026, 0.011)
                    v += 0.24 * gauss(d, 0.17, 0.040)
                }
            }
            return v

        case .avblock3:
            let pCycle = 0.76
            let pU = seconds.truncatingRemainder(dividingBy: pCycle) / pCycle
            var v = 0.17 * gauss(pU, 0.22, 0.035)

            let qrsCycle = 1.56
            let qU = seconds.truncatingRemainder(dividingBy: qrsCycle) / qrsCycle
            v -= 0.12 * gauss(qU, 0.42, 0.018)
            v += 0.92 * gauss(qU, 0.47, 0.024)
            v -= 0.32 * gauss(qU, 0.53, 0.024)
            v -= 0.18 * gauss(qU, 0.67, 0.050)
            return v

        case .vtach:
            let cycle = 0.36
            let u = seconds.truncatingRemainder(dividingBy: cycle) / cycle
            var v = 0.0
            v += 0.98 * gauss(u, 0.32, 0.095)
            v -= 0.72 * gauss(u, 0.68, 0.115)
            v += 0.18 * sin(u * 2.0 * .pi)
            return v

        case .torsade:
            let envelope = 0.18 + 0.88 * abs(sin(seconds * 1.95 + 0.4))
            let twistPhase = seconds * 24.5 + 0.7 * sin(seconds * 2.4)
            let carrier = sin(twistPhase) + 0.25 * sin(2.0 * twistPhase + 0.5)
            let axisDrift = 0.16 * cos(seconds * 1.95)
            return envelope * carrier * 0.82 + axisDrift

        case .hyperkalemia:
            let cycle = 0.90
            let u = seconds.truncatingRemainder(dividingBy: cycle) / cycle
            var v = 0.0
            v += 0.04 * gauss(u, 0.14, 0.045)
            v -= 0.14 * gauss(u, 0.30, 0.018)
            v += 0.78 * gauss(u, 0.36, 0.026)
            v -= 0.24 * gauss(u, 0.43, 0.024)
            v += 0.96 * gauss(u, 0.63, 0.036)
            return v

        case .wpw:
            let cycle = 0.80
            let u = seconds.truncatingRemainder(dividingBy: cycle) / cycle
            var v = 0.0
            v += 0.15 * gauss(u, 0.18, 0.026)
            if u >= 0.23 && u < 0.34 {
                let ramp = (u - 0.23) / 0.11
                v += 0.44 * ramp
            }
            v += 0.96 * gauss(u, 0.365, 0.017)
            v -= 0.20 * gauss(u, 0.415, 0.016)
            v -= 0.18 * gauss(u, 0.60, 0.052)
            return v

        case .pacemaker:
            let cycle = 0.86
            let u = seconds.truncatingRemainder(dividingBy: cycle) / cycle
            var v = 0.0
            v += 0.95 * gauss(u, 0.28, 0.0035)
            v -= 0.88 * gauss(u, 0.35, 0.032)
            v -= 0.42 * gauss(u, 0.41, 0.026)
            v += 0.38 * gauss(u, 0.61, 0.062)
            return v
        }
    }

    private func sinusBeat(u: Double) -> Double {
        var v = 0.0
        v += 0.14 * gauss(u, 0.18, 0.028)
        v -= 0.10 * gauss(u, 0.32, 0.009)
        v += 1.05 * gauss(u, 0.35, 0.012)
        v -= 0.22 * gauss(u, 0.385, 0.012)
        v += 0.26 * gauss(u, 0.58, 0.052)
        return v
    }
}

// MARK: - Hospital Lab Befundblatt View

struct LabPanelView: View {
    var title: String? = nil
    let items: [LabItem]
    var caption: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Image(systemName: "testtube.2")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Theme.primary)
                Text(title ?? "Laborbefund")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)
                Spacer()
                Text("Referenz")
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(Theme.textMuted)
            }

            VStack(spacing: 0) {
                ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                    LabRowView(item: item)
                    if index < items.count - 1 {
                        Divider()
                            .overlay(Theme.border.opacity(0.6))
                    }
                }
            }
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(Theme.border, lineWidth: 1)
            )

            if let caption, !caption.isEmpty {
                Text(caption)
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Theme.surfaceElevated)
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(Theme.border, lineWidth: 1)
                )
        )
    }
}

private struct LabRowView: View {
    let item: LabItem

    private var statusColor: Color {
        switch item.status {
        case .normal: return Theme.emerald
        case .low: return Theme.cobalt
        case .high: return Theme.amber
        case .criticalLow, .criticalHigh: return Theme.crimson
        }
    }

    private var statusTint: Color {
        switch item.status {
        case .normal: return Theme.emeraldTint
        case .low: return Theme.cobaltTint
        case .high: return Theme.amberTint
        case .criticalLow, .criticalHigh: return Theme.crimsonTint
        }
    }

    private var statusSymbol: String {
        switch item.status {
        case .normal: return "OK"
        case .low: return "↓"
        case .high: return "↑"
        case .criticalLow: return "↓↓"
        case .criticalHigh: return "↑↑"
        }
    }

    var body: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text(item.name)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(Theme.textPrimary)
                Text(item.reference)
                    .font(.caption2)
                    .foregroundStyle(Theme.textMuted)
            }
            Spacer(minLength: 8)
            HStack(spacing: 6) {
                Text("\(item.value) \(item.unit)")
                    .font(.subheadline.monospacedDigit().weight(item.status == .normal ? .medium : .bold))
                    .foregroundStyle(item.status == .normal ? Theme.textPrimary : statusColor)
                Text(statusSymbol)
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(statusColor)
                    .frame(minWidth: 26)
                    .padding(.vertical, 3)
                    .padding(.horizontal, 5)
                    .background(statusTint, in: Capsule())
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
    }
}

// MARK: - Bedside Vitals Monitor View

struct VitalsMonitorView: View {
    let vitals: Vitals

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Circle()
                    .fill(Theme.emerald)
                    .frame(width: 7, height: 7)
                Text("MONITOR · VITALPARAMETER")
                    .font(.caption2.weight(.bold).monospaced())
                    .foregroundStyle(Color(hex: 0x94A3B8))
                Spacer()
                Text("GCS \(vitals.gcs)/15")
                    .font(.caption2.weight(.bold).monospaced())
                    .foregroundStyle(vitals.gcs < 14 ? Color(hex: 0xF87171) : Color(hex: 0xE2E8F0))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(
                        (vitals.gcs < 14 ? Color(hex: 0xEF4444).opacity(0.25) : Color.white.opacity(0.1)),
                        in: Capsule()
                    )
            }

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                VitalTile(
                    label: "HF",
                    value: "\(vitals.hr)",
                    unit: "/min",
                    accent: Color(hex: 0x4ADE80),
                    isAlert: vitals.hr < 50 || vitals.hr > 110
                )
                VitalTile(
                    label: "RR",
                    value: "\(vitals.bpSys)/\(vitals.bpDia)",
                    unit: "mmHg",
                    accent: Color(hex: 0xF87171),
                    isAlert: vitals.bpSys < 95 || vitals.bpSys >= 180
                )
                VitalTile(
                    label: "SpO₂",
                    value: "\(vitals.spo2)%",
                    unit: "RL",
                    accent: Color(hex: 0x38BDF8),
                    isAlert: vitals.spo2 < 92
                )
                VitalTile(
                    label: "AF",
                    value: "\(vitals.rr)",
                    unit: "/min",
                    accent: Color(hex: 0xFBBF24),
                    isAlert: vitals.rr < 10 || vitals.rr >= 22
                )
                VitalTile(
                    label: "Temp",
                    value: String(format: "%.1f", vitals.temp).replacingOccurrences(of: ".", with: ","),
                    unit: "°C",
                    accent: Color(hex: 0xC084FC),
                    isAlert: vitals.temp >= 38.3 || vitals.temp < 36.0
                )
                VitalTile(
                    label: "MAP",
                    value: "\(Int(round(Double(vitals.bpSys + 2 * vitals.bpDia) / 3.0)))",
                    unit: "mmHg",
                    accent: Color(hex: 0xFB923C),
                    isAlert: (vitals.bpSys + 2 * vitals.bpDia) / 3 < 65
                )
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color(hex: 0x0F172A))
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.08), lineWidth: 1)
                )
        )
    }
}

private struct VitalTile: View {
    let label: String
    let value: String
    let unit: String
    let accent: Color
    let isAlert: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack {
                Text(label)
                    .font(.caption2.weight(.bold).monospaced())
                    .foregroundStyle(accent)
                Spacer()
                if isAlert {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 10))
                        .foregroundStyle(Color(hex: 0xF87171))
                }
            }
            Text(value)
                .font(.system(size: 18, weight: .bold, design: .rounded).monospacedDigit())
                .foregroundStyle(isAlert ? Color(hex: 0xFCA5A5) : .white)
                .minimumScaleFactor(0.75)
                .lineLimit(1)
            Text(unit)
                .font(.system(size: 10, design: .monospaced))
                .foregroundStyle(Color(hex: 0x94A3B8))
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(isAlert ? Color(hex: 0xEF4444).opacity(0.18) : Color.white.opacity(0.05))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(isAlert ? Color(hex: 0xF87171).opacity(0.5) : Color.clear, lineWidth: 1)
                )
        )
    }
}
