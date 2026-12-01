import SwiftUI

public struct BurnDressingProcedureView: View {
    public var onDismiss: () -> Void
    public var onBackToHome: (() -> Void)? = nil

    private enum Step {
        case intro
        case chooseMeds
        case dragIV
        case dragNasal
        case ivDelivered
        case nasalSpraying
        case nasalDelivered
    }

    @State private var currentStep: Step = .intro
    @State private var isSoundMuted: Bool = false
    @State private var isFloating: Bool = false
    @State private var isDraggingMed: Bool = false
    @State private var isTargetPulsing: Bool = false
    @State private var showSprayMist: Bool = false
    @State private var dragOffset: CGSize = .zero

    public init(onDismiss: @escaping () -> Void, onBackToHome: (() -> Void)? = nil) {
        self.onDismiss = onDismiss
        self.onBackToHome = onBackToHome
    }

    private var promptText: String {
        switch currentStep {
        case .intro:
            return "Lets help our patient change their burn dressing!"
        case .chooseMeds:
            return "Step 1: Give pain medicine. Should we use an IV or nasal medicine?"
        case .dragIV:
            return "Drag the IV to the patient's non-burned arm."
        case .dragNasal:
            return "Drag the nasal medicine to the patient's nose."
        case .ivDelivered:
            return "Great job! The IV pain medicine is helping our patient stay comfortable."
        case .nasalSpraying, .nasalDelivered:
            return "Great job! The nasal pain medicine is helping our patient stay comfortable."
        }
    }

    public var body: some View {
        GeometryReader { geometry in
            let safeTop = geometry.safeAreaInsets.top
            let stageSize = fittedStageSize(in: geometry.size)

            ZStack(alignment: .top) {
                LinearGradient(
                    colors: [Color(hex: "8e97a1"), Color(hex: "768492")],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()

                // Ambient blurred room backdrop
                Image("BurnDressingWelcome")
                    .resizable()
                    .scaledToFill()
                    .frame(width: geometry.size.width, height: geometry.size.height)
                    .blur(radius: 14)
                    .brightness(-0.04)
                    .scaleEffect(1.08)
                    .clipped()
                    .ignoresSafeArea()

                // 1366:1024 interactive stage
                ZStack {
                    Image("BurnDressingWelcome")
                        .resizable()
                        .frame(width: stageSize.width, height: stageSize.height)

                    // Target guidance circle glow point (MRI-style)
                    if currentStep == .dragIV {
                        mriGlowPoint(size: 38)
                            .position(x: stageSize.width * 0.705, y: stageSize.height * 0.625)
                    } else if currentStep == .dragNasal {
                        mriGlowPoint(size: 24)
                            .position(x: stageSize.width * 0.668, y: stageSize.height * 0.392)
                    }

                    // Draggable floating & glowing IV Meds
                    if currentStep == .dragIV || currentStep == .ivDelivered {
                        let basePos = CGPoint(
                            x: stageSize.width * (currentStep == .ivDelivered ? 0.705 : 0.197),
                            y: stageSize.height * (currentStep == .ivDelivered ? 0.625 : 0.525)
                        )
                        let shrinkScale: CGFloat = (isDraggingMed || currentStep == .ivDelivered) ? 0.67 : 1.0
                        Image("BurnDressingIVMeds")
                            .resizable()
                            .scaledToFit()
                            .frame(width: stageSize.width * 0.105)
                            .scaleEffect(shrinkScale)
                            .animation(.easeOut(duration: 0.16), value: shrinkScale)
                            .shadow(
                                color: currentStep == .dragIV ? Color(hex: "38bdf8").opacity(0.92) : Color.black.opacity(0.3),
                                radius: currentStep == .dragIV ? 14 : 6
                            )
                            .offset(
                                x: currentStep == .dragIV ? dragOffset.width : 0,
                                y: currentStep == .dragIV ? dragOffset.height + (isDraggingMed ? 0 : (isFloating ? -9 : 0)) : 0
                            )
                            .position(basePos)
                            .gesture(
                                DragGesture()
                                    .onChanged { value in
                                        guard currentStep == .dragIV else { return }
                                        isDraggingMed = true
                                        dragOffset = value.translation
                                        let cur = CGPoint(x: basePos.x + value.translation.width, y: basePos.y + value.translation.height)
                                        let target = CGPoint(x: stageSize.width * 0.705, y: stageSize.height * 0.625)
                                        if hypot(cur.x - target.x, cur.y - target.y) < stageSize.width * 0.095 {
                                            completeDelivery(to: .ivDelivered)
                                        }
                                    }
                                    .onEnded { _ in
                                        isDraggingMed = false
                                        if currentStep == .dragIV {
                                            withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
                                                dragOffset = .zero
                                            }
                                        }
                                    }
                            )
                    }

                    // Draggable floating & glowing Nasal Meds
                    if currentStep == .dragNasal || currentStep == .nasalSpraying {
                        let basePos = CGPoint(
                            x: stageSize.width * (currentStep == .nasalSpraying ? 0.635 : 0.197),
                            y: stageSize.height * (currentStep == .nasalSpraying ? 0.415 : 0.520)
                        )
                        let shrinkScale: CGFloat = (isDraggingMed || currentStep == .nasalSpraying) ? 0.745 : 1.0
                        Image("BurnDressingNasalMeds")
                            .resizable()
                            .scaledToFit()
                            .frame(width: stageSize.width * 0.115)
                            .scaleEffect(shrinkScale)
                            .animation(.easeOut(duration: 0.16), value: shrinkScale)
                            .shadow(
                                color: currentStep == .dragNasal ? Color(hex: "38bdf8").opacity(0.92) : Color.black.opacity(0.3),
                                radius: currentStep == .dragNasal ? 14 : 6
                            )
                            .offset(
                                x: currentStep == .dragNasal ? dragOffset.width : 0,
                                y: currentStep == .dragNasal ? dragOffset.height + (isDraggingMed ? 0 : (isFloating ? -9 : 0)) : 0
                            )
                            .position(basePos)
                            .gesture(
                                DragGesture()
                                    .onChanged { value in
                                        guard currentStep == .dragNasal else { return }
                                        isDraggingMed = true
                                        dragOffset = value.translation
                                        let cur = CGPoint(x: basePos.x + value.translation.width, y: basePos.y + value.translation.height)
                                        let target = CGPoint(x: stageSize.width * 0.665, y: stageSize.height * 0.385)
                                        if hypot(cur.x - target.x, cur.y - target.y) < stageSize.width * 0.09 {
                                            deliverNasalSpray()
                                        }
                                    }
                                    .onEnded { _ in
                                        isDraggingMed = false
                                        if currentStep == .dragNasal {
                                            withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
                                                dragOffset = .zero
                                            }
                                        }
                                    }
                            )
                    }

                    if showSprayMist {
                        Circle()
                            .fill(
                                RadialGradient(
                                    colors: [Color.white.opacity(0.85), Color(hex: "bae6fd").opacity(0.55), Color.clear],
                                    center: .center,
                                    startRadius: 2,
                                    endRadius: 42
                                )
                            )
                            .frame(width: 84, height: 84)
                            .position(x: stageSize.width * 0.665, y: stageSize.height * 0.385)
                            .transition(.scale.combined(with: .opacity))
                    }

                    if currentStep == .chooseMeds {
                        HStack(spacing: 20) {
                            choiceButton(title: "IV") {
                                HapticManager.shared.buttonTap()
                                dragOffset = .zero
                                withAnimation(.easeInOut(duration: 0.25)) {
                                    currentStep = .dragIV
                                }
                            }
                            choiceButton(title: "Nasal") {
                                HapticManager.shared.buttonTap()
                                dragOffset = .zero
                                withAnimation(.easeInOut(duration: 0.25)) {
                                    currentStep = .dragNasal
                                }
                            }
                        }
                    }
                }
                .frame(width: stageSize.width, height: stageSize.height)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(Rectangle())
                .onTapGesture {
                    if currentStep == .intro {
                        withAnimation(.easeInOut(duration: 0.25)) {
                            currentStep = .chooseMeds
                        }
                    }
                }

                // Top Bar + Translucent Prompt Bar
                VStack(spacing: 8) {
                    HStack {
                        Button(action: {
                            HapticManager.shared.lightTap()
                            onDismiss()
                        }) {
                            HStack(spacing: 4) {
                                Image(systemName: "chevron.left")
                                    .font(.system(size: 13, weight: .bold))
                                Text("Procedures")
                                    .font(.system(size: 14, weight: .bold, design: .rounded))
                            }
                            .foregroundColor(.white)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(.ultraThinMaterial)
                            .clipShape(Capsule())
                        }

                        Spacer()

                        HStack(spacing: 8) {
                            Button(action: {
                                isSoundMuted.toggle()
                                HapticManager.shared.lightTap()
                            }) {
                                Image(systemName: isSoundMuted ? "speaker.slash.fill" : "speaker.wave.2.fill")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundColor(.white)
                                    .frame(width: 36, height: 36)
                                    .background(.ultraThinMaterial)
                                    .clipShape(Circle())
                            }

                            Button(action: {
                                HapticManager.shared.lightTap()
                                dragOffset = .zero
                                withAnimation(.easeInOut(duration: 0.25)) {
                                    currentStep = .intro
                                }
                                DispatchQueue.main.asyncAfter(deadline: .now() + 2.4) {
                                    if currentStep == .intro {
                                        withAnimation(.easeInOut(duration: 0.25)) {
                                            currentStep = .chooseMeds
                                        }
                                    }
                                }
                            }) {
                                Image(systemName: "arrow.clockwise")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundColor(.white)
                                    .frame(width: 36, height: 36)
                                    .background(.ultraThinMaterial)
                                    .clipShape(Circle())
                            }

                            Button(action: {
                                HapticManager.shared.lightTap()
                                if let onBackToHome = onBackToHome {
                                    onBackToHome()
                                } else {
                                    onDismiss()
                                }
                            }) {
                                Image(systemName: "house.fill")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundColor(.white)
                                    .frame(width: 36, height: 36)
                                    .background(.ultraThinMaterial)
                                    .clipShape(Circle())
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, max(24, safeTop) + 10)

                    HStack(spacing: 10) {
                        Circle()
                            .fill(Color(hex: "fbbf24"))
                            .frame(width: 8, height: 8)
                        Text(promptText)
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(.white)
                            .multilineTextAlignment(.center)
                            .shadow(color: .black.opacity(0.65), radius: 2, x: 0, y: 1)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 10)
                    .background(Color.black.opacity(0.26))
                    .background(.ultraThinMaterial)
                }
            }
            .ignoresSafeArea()
            .onAppear {
                withAnimation(.easeInOut(duration: 1.2).repeatForever(autoreverses: true)) {
                    isFloating = true
                }
                withAnimation(.easeOut(duration: 1.8).repeatForever(autoreverses: false)) {
                    isTargetPulsing = true
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 2.4) {
                    if currentStep == .intro {
                        withAnimation(.easeInOut(duration: 0.25)) {
                            currentStep = .chooseMeds
                        }
                    }
                }
            }
        }
    }

    private func mriGlowPoint(size: CGFloat = 38) -> some View {
        ZStack {
            Circle()
                .stroke(Color(hex: "00e5ff"), lineWidth: 2.2)
                .frame(width: size, height: size)
                .scaleEffect(isTargetPulsing ? 1.55 : 0.95)
                .opacity(isTargetPulsing ? 0.0 : 0.85)
            Circle()
                .stroke(Color(hex: "00e5ff"), lineWidth: 2.6)
                .background(Circle().fill(Color(hex: "00e5ff").opacity(0.14)))
                .frame(width: size, height: size)
                .shadow(color: Color(hex: "00e5ff").opacity(0.85), radius: 10)
        }
        .allowsHitTesting(false)
    }

    private func completeDelivery(to step: Step) {
        HapticManager.shared.buttonTap()
        isDraggingMed = false
        dragOffset = .zero
        withAnimation(.easeInOut(duration: 0.25)) {
            currentStep = step
        }
    }

    private func deliverNasalSpray() {
        HapticManager.shared.buttonTap()
        isDraggingMed = false
        dragOffset = .zero
        withAnimation(.easeInOut(duration: 0.22)) {
            currentStep = .nasalSpraying
            showSprayMist = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.95) {
            withAnimation(.easeOut(duration: 0.35)) {
                showSprayMist = false
                currentStep = .nasalDelivered
            }
        }
    }

    private func choiceButton(title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 16, weight: .bold, design: .rounded))
                .foregroundColor(.white)
                .frame(minWidth: 112)
                .padding(.horizontal, 24)
                .padding(.vertical, 13)
                .background(
                    LinearGradient(
                        colors: [Color(hex: "7b0050"), Color(hex: "591a3f")],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .clipShape(Capsule())
                .overlay(Capsule().stroke(Color.white.opacity(0.45), lineWidth: 1.5))
                .shadow(color: Color.black.opacity(0.32), radius: 10, x: 0, y: 6)
        }
        .buttonStyle(BouncyButtonStyle(scaleAmount: 0.96))
    }

    private func fittedStageSize(in container: CGSize) -> CGSize {
        let aspect: CGFloat = 1366.0 / 1024.0
        guard container.width > 0 && container.height > 0 else { return .zero }
        if container.width / container.height > aspect {
            let h = container.height
            return CGSize(width: h * aspect, height: h)
        } else {
            let w = container.width
            return CGSize(width: w, height: w / aspect)
        }
    }
}
