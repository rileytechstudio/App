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
        case chooseTeam
        case dressingPPE
        case ppeComplete
        case tubRoom
        case tubRoomPt
        case bandageIntro
        case bandageCut
        case bandageCutDone
        case bandageSoak
        case bandageSoakDone
        case tubRoomClickPt
        case tubRoomChanged
        case burnWash
        case burnWashDone
        case burnExamined
        case burnOTROM
    }

    private struct WashSud: Identifiable {
        let id = UUID()
        let x: CGFloat
        let y: CGFloat
        let size: CGFloat
        let isDrip: Bool
    }

    private enum CareTeam: String {
        case nurse
        case doctor
    }

    private enum PPEItem: String, CaseIterable {
        case hat, mask, gown, gloves
    }

    @State private var currentStep: Step = .intro
    @State private var selectedTeam: CareTeam = .doctor
    @State private var wornPPE: Set<PPEItem> = []
    @State private var isPromptVisible: Bool = true
    @State private var isSoundMuted: Bool = false
    @State private var isFloating: Bool = false
    @State private var isDraggingMed: Bool = false
    @State private var isTargetPulsing: Bool = false
    @State private var showSprayMist: Bool = false
    @State private var dragOffset: CGSize = .zero

    @State private var activeDraggingPPE: PPEItem? = nil
    @State private var ppeDragOffset: CGSize = .zero
    @State private var isOverCharacter: Bool = false
    @State private var showTubMedPluses: Bool = false
    @State private var bandageMinProj: CGFloat = 1.0
    @State private var bandageMaxProj: CGFloat = 0.0
    @State private var scissorsOffset: CGSize = .zero
    @State private var waterDragOffset: CGSize = .zero
    @State private var isDraggingWater: Bool = false
    @State private var isSoakingWater: Bool = false
    @State private var waterPulseUp: Bool = false
    @State private var soakProgress: CGFloat = 0
    @State private var soakTimer: Timer? = nil
    @State private var washDragOffset: CGSize = .zero
    @State private var isDraggingWashcloth: Bool = false
    @State private var isScrubbingBurn: Bool = false
    @State private var washProgress: CGFloat = 0
    @State private var washSuds: [WashSud] = []
    @State private var lastWashPoint: CGPoint? = nil
    @State private var lastSudTime: Date = .distantPast
    @State private var hasTriggeredWashOnce: Bool = false
    @State private var scrubPreviewRatio: CGFloat? = nil
    @State private var otRomFrameIndex: Int = 0
    @State private var otRomTimer: Timer? = nil

    public init(onDismiss: @escaping () -> Void, onBackToHome: (() -> Void)? = nil) {
        self.onDismiss = onDismiss
        self.onBackToHome = onBackToHome
    }

    private var isChangingRoomPhase: Bool {
        currentStep == .chooseTeam || currentStep == .dressingPPE || currentStep == .ppeComplete
    }

    private var isTubRoomPhase: Bool {
        currentStep == .tubRoom || currentStep == .tubRoomPt || currentStep == .bandageIntro || currentStep == .bandageCut || currentStep == .bandageCutDone || currentStep == .bandageSoak || currentStep == .bandageSoakDone || currentStep == .tubRoomClickPt || currentStep == .tubRoomChanged || currentStep == .burnWash || currentStep == .burnWashDone || currentStep == .burnExamined || currentStep == .burnOTROM
    }

    private var ambientBackdropImageName: String {
        if currentStep == .burnOTROM {
            return "BurnDressingInTubOTROM1"
        } else if currentStep == .burnExamined {
            return "BurnDressingInTubExamined"
        } else if currentStep == .bandageCut || currentStep == .bandageCutDone || currentStep == .bandageSoak || currentStep == .bandageSoakDone || currentStep == .burnWash || currentStep == .burnWashDone {
            return "BurnDressingBandageBackground"
        } else if currentStep == .tubRoomChanged {
            return "BurnDressingInTub"
        } else if currentStep == .tubRoomClickPt {
            return "BurnDressingTubRoomWithPtBurnExposed"
        } else if currentStep == .tubRoomPt || currentStep == .bandageIntro {
            return "BurnDressingTubRoomWithPt"
        } else if currentStep == .tubRoom {
            return "BurnDressingTubRoom"
        } else if isChangingRoomPhase {
            return "BurnDressingDressingRoom"
        } else {
            return "BurnDressingWelcome"
        }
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
        case .chooseTeam:
            return "Our care team will need to change to help our patient to the tub room. Select the nurse or the doctor to get dressed!"
        case .dressingPPE:
            return "Drag an item onto the \(selectedTeam.rawValue) to put it on!"
        case .ppeComplete:
            return "Great job! Our \(selectedTeam.rawValue) is all dressed and ready for the tub room!"
        case .tubRoom:
            return "Now we're heading into the tub room!"
        case .tubRoomPt:
            return "Another round of medication is given to our patient here in the tub room to help them stay comfortable."
        case .bandageIntro:
            return "Before changing clothes, let's remove our patient's bandages!"
        case .bandageCut:
            return "Drag your finger along the dotted line to cut off the bandages!"
        case .bandageCutDone:
            return "Great job! The bandage is cut open."
        case .bandageSoak:
            return "Sometimes parts of the bandage may get stuck. Hold the water droplet over the pieces of bandage to soak them off!"
        case .bandageSoakDone:
            return "Great job! The stuck bandage pieces soaked right off."
        case .tubRoomClickPt:
            return "Click on the patient to help them change out of their clothing!"
        case .tubRoomChanged:
            return "Great job! Our patient is changed and ready in the tub."
        case .burnWash:
            return washProgress >= 0.30
                ? "Keep scrubbing gently until the burn looks healthy and clean!"
                : "Let's take care of the burn by carefully washing and scrubbing with the washcloth!"
        case .burnWashDone:
            return "Great job! The burn looks clean and the patient's skin is healthy and cared for."
        case .burnExamined:
            return "Next, the doctor and nurse check the patient's burn. Looks good!"
        case .burnOTROM:
            return "Next, an occupational therapist helps with gentle range of motion exercises to keep the arm flexible and healing well!"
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
                Image(ambientBackdropImageName)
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
                    if isTubRoomPhase {
                        Image(currentStep == .tubRoomClickPt ? "BurnDressingTubRoomWithPtBurnExposed" : "BurnDressingTubRoomWithPt")
                            .resizable()
                            .frame(width: stageSize.width, height: stageSize.height)
                        Image("BurnDressingInTub")
                            .resizable()
                            .frame(width: stageSize.width, height: stageSize.height)
                            .opacity(currentStep == .tubRoomChanged ? 1 : 0)
                            .animation(.easeInOut(duration: 0.75), value: currentStep)

                        if showTubMedPluses {
                            tubMedPlusOverlay(stageSize: stageSize)
                        }

                        if currentStep == .tubRoomChanged {
                            tubAmbientBubblesOverlay(stageSize: stageSize)
                        }

                        if currentStep == .bandageCut || currentStep == .bandageCutDone || currentStep == .bandageSoak || currentStep == .bandageSoakDone {
                            bandageCutOverlay(stageSize: stageSize)
                        }

                        if currentStep == .burnWash || currentStep == .burnWashDone {
                            burnWashOverlay(stageSize: stageSize)
                                .transition(.opacity)
                        }

                        if currentStep == .burnExamined {
                            burnExaminedOverlay(stageSize: stageSize)
                                .transition(.opacity)
                        }

                        if currentStep == .burnOTROM {
                            burnOTROMOverlay(stageSize: stageSize)
                                .transition(.opacity)
                        }

                        if currentStep == .tubRoomClickPt {
                            Button(action: {
                                HapticManager.shared.buttonTap()
                                withAnimation(.easeInOut(duration: 0.85)) {
                                    currentStep = .tubRoomChanged
                                    isPromptVisible = true
                                }
                                if !hasTriggeredWashOnce {
                                    hasTriggeredWashOnce = true
                                    DispatchQueue.main.asyncAfter(deadline: .now() + 2.4) {
                                        guard currentStep == .tubRoomChanged else { return }
                                        withAnimation(.easeInOut(duration: 0.55)) {
                                            currentStep = .burnWash
                                            isPromptVisible = true
                                        }
                                    }
                                }
                            }) {
                                Color.clear
                                    .contentShape(Rectangle())
                            }
                            .frame(width: stageSize.width * 0.32, height: stageSize.height * 0.42)
                            .position(x: stageSize.width * 0.30, y: stageSize.height * 0.43)
                        }
                    } else if !isChangingRoomPhase {
                        Image("BurnDressingWelcome")
                            .resizable()
                            .frame(width: stageSize.width, height: stageSize.height)

                        if currentStep == .dragIV {
                            mriGlowPoint(size: 38)
                                .position(x: stageSize.width * 0.740, y: stageSize.height * 0.623)
                        } else if currentStep == .dragNasal {
                            mriGlowPoint(size: 24)
                                .position(x: stageSize.width * 0.668, y: stageSize.height * 0.392)
                        }

                        if currentStep == .dragIV || currentStep == .ivDelivered {
                            let isLocked = currentStep == .ivDelivered
                            let basePos = CGPoint(
                                x: stageSize.width * (isLocked ? 0.722 : 0.197),
                                y: stageSize.height * (isLocked ? 0.638 : 0.525)
                            )
                            let shrinkScale: CGFloat = (isDraggingMed || isLocked) ? 0.67 : 1.0
                            Image(currentStep == .ivDelivered ? "BurnDressingIVWithTube2" : "BurnDressingIVMeds")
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
                                    y: currentStep == .dragIV ? dragOffset.height + (isDraggingMed ? 0 : (isFloating ? -9 : 0)) : (isLocked ? stageSize.width * 0.036 : 0)
                                )
                                .position(basePos)
                                .gesture(
                                    DragGesture()
                                        .onChanged { value in
                                            guard currentStep == .dragIV else { return }
                                            isDraggingMed = true
                                            dragOffset = value.translation
                                            let cur = CGPoint(x: basePos.x + value.translation.width, y: basePos.y + value.translation.height)
                                            let target = CGPoint(x: stageSize.width * 0.740, y: stageSize.height * 0.623)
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
                                            let target = CGPoint(x: stageSize.width * 0.668, y: stageSize.height * 0.392)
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
                                .position(x: stageSize.width * 0.668, y: stageSize.height * 0.392)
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
                    } else {
                        // Phase 2: Changing Room Scene
                        Image("BurnDressingDressingRoom")
                            .resizable()
                            .frame(width: stageSize.width, height: stageSize.height)

                        if currentStep == .chooseTeam {
                            HStack(spacing: stageSize.width * 0.10) {
                                characterChoiceCard(imageName: "BurnDressingDoctorChoice", label: "Doctor", stageSize: stageSize) {
                                    selectCareTeam(.doctor)
                                }
                                characterChoiceCard(imageName: "BurnDressingNurseChoice", label: "Nurse", stageSize: stageSize) {
                                    selectCareTeam(.nurse)
                                }
                            }
                        } else {
                            // Layered Character
                            Group {
                                Image(characterBaseImageName)
                                    .resizable()
                                    .frame(width: stageSize.width, height: stageSize.height)
                                if selectedTeam == .nurse {
                                    if wornPPE.contains(.gown) {
                                        Image("BurnDressingWornYellowGown")
                                            .resizable()
                                            .frame(width: stageSize.width, height: stageSize.height)
                                    }
                                    if wornPPE.contains(.gloves) {
                                        Image("BurnDressingWornGloves")
                                            .resizable()
                                            .frame(width: stageSize.width, height: stageSize.height)
                                    }
                                    if wornPPE.contains(.hat) {
                                        Image("BurnDressingWornHairNet")
                                            .resizable()
                                            .frame(width: stageSize.width, height: stageSize.height)
                                    }
                                    if wornPPE.contains(.mask) {
                                        Image("BurnDressingWornMask")
                                            .resizable()
                                            .frame(width: stageSize.width, height: stageSize.height)
                                    }
                                }
                            }
                            .scaleEffect(1.22)
                            .transaction { $0.animation = nil }

                            // Surrounding Draggable PPE Items
                            ForEach(PPEItem.allCases, id: \.self) { item in
                                if !wornPPE.contains(item) {
                                    ppeDraggableView(item: item, stageSize: stageSize)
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
                                resetProcedure()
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

                    if isPromptVisible {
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
                        .transition(.opacity)
                    }

                    Spacer()

                    bottomScrubBar
                        .padding(.bottom, max(16, geometry.safeAreaInsets.bottom + 8))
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

    private var characterBaseImageName: String {
        if selectedTeam == .doctor {
            let h = wornPPE.contains(.hat) ? "1" : "0"
            let m = wornPPE.contains(.mask) ? "1" : "0"
            let g = wornPPE.contains(.gown) ? "1" : "0"
            let v = wornPPE.contains(.gloves) ? "1" : "0"
            return "BurnDressingDoctorState_\(h)\(m)\(g)\(v)"
        } else {
            return wornPPE.contains(.gown) ? "BurnDressingNurseGownBase" : "BurnDressingNurseBase"
        }
    }

    @ViewBuilder
    private func ppeDraggableView(item: PPEItem, stageSize: CGSize) -> some View {
        let info: (img: String, label: String, x: CGFloat, y: CGFloat, w: CGFloat) = {
            switch item {
            case .hat: return ("BurnDressingPPEHairNet", "Hair cap", 0.148, 0.27, 0.135)
            case .mask: return ("BurnDressingPPEMask", "Mask", 0.145, 0.63, 0.14)
            case .gown: return ("BurnDressingPPEGown", "Gown", 0.852, 0.27, 0.135)
            case .gloves: return ("BurnDressingPPEGloves", "Gloves", 0.845, 0.65, 0.14)
            }
        }()
        let isDraggingThis = activeDraggingPPE == item
        let basePos = CGPoint(x: stageSize.width * info.x, y: stageSize.height * info.y)

        VStack(spacing: 6) {
            Image(info.img)
                .resizable()
                .scaledToFit()
                .frame(width: stageSize.width * info.w)
                .scaleEffect(isDraggingThis ? 1.06 : 1.0)
                .shadow(color: Color(hex: "38bdf8").opacity(isDraggingThis ? 1.0 : 0.85), radius: isDraggingThis ? 18 : 12)

            Text(info.label)
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundColor(.white)
                .padding(.horizontal, 12)
                .padding(.vertical, 4)
                .background(Color.black.opacity(0.65))
                .overlay(
                    Capsule()
                        .stroke(Color.white.opacity(0.25), lineWidth: 1)
                )
                .clipShape(Capsule())
                .opacity(isDraggingThis ? 0 : 1)
        }
        .offset(
            x: isDraggingThis ? ppeDragOffset.width : 0,
            y: isDraggingThis ? ppeDragOffset.height : (isFloating ? -8 : 0)
        )
        .position(basePos)
        .zIndex(isDraggingThis ? 35 : 25)
            .gesture(
                DragGesture()
                    .onChanged { value in
                        if isPromptVisible {
                            withAnimation(.easeOut(duration: 0.2)) {
                                isPromptVisible = false
                            }
                        }
                        activeDraggingPPE = item
                        ppeDragOffset = value.translation
                        let curX = (basePos.x + value.translation.width) / stageSize.width
                        let curY = (basePos.y + value.translation.height) / stageSize.height
                        isOverCharacter = (curX >= 0.36 && curX <= 0.64 && curY >= 0.18 && curY <= 0.84)
                    }
                    .onEnded { value in
                        let curX = (basePos.x + value.translation.width) / stageSize.width
                        let curY = (basePos.y + value.translation.height) / stageSize.height
                        let droppedOnChar = (curX >= 0.36 && curX <= 0.64 && curY >= 0.18 && curY <= 0.84)
                        activeDraggingPPE = nil
                        isOverCharacter = false
                        ppeDragOffset = .zero
                        if droppedOnChar {
                            equipPPE(item)
                        }
                    }
            )
    }

    private func selectCareTeam(_ team: CareTeam) {
        HapticManager.shared.buttonTap()
        selectedTeam = team
        wornPPE = []
        withAnimation(.easeInOut(duration: 0.25)) {
            isPromptVisible = true
            currentStep = .dressingPPE
        }
    }

    private func equipPPE(_ item: PPEItem) {
        HapticManager.shared.buttonTap()
        withAnimation(.easeInOut(duration: 0.2)) {
            _ = wornPPE.insert(item)
            if wornPPE.count == PPEItem.allCases.count {
                currentStep = .ppeComplete
                isPromptVisible = true
                DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                    guard currentStep == .ppeComplete else { return }
                    withAnimation(.easeInOut(duration: 0.6)) {
                        currentStep = .tubRoomPt
                        isPromptVisible = true
                    }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.65) {
                        guard currentStep == .tubRoomPt else { return }
                        showTubMedPluses = true
                        DispatchQueue.main.asyncAfter(deadline: .now() + 2.8) {
                            guard currentStep == .tubRoomPt else { return }
                            showTubMedPluses = false
                            withAnimation(.easeInOut(duration: 0.3)) {
                                currentStep = .bandageIntro
                                isPromptVisible = true
                            }
                            DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) {
                                guard currentStep == .bandageIntro else { return }
                                bandageMinProj = 1.0
                                bandageMaxProj = 0.0
                                scissorsOffset = .zero
                                withAnimation(.easeInOut(duration: 0.55)) {
                                    currentStep = .bandageCut
                                    isPromptVisible = true
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    private func resetProcedure() {
        dragOffset = .zero
        ppeDragOffset = .zero
        activeDraggingPPE = nil
        isOverCharacter = false
        showTubMedPluses = false
        bandageMinProj = 1.0
        bandageMaxProj = 0.0
        scissorsOffset = .zero
        waterDragOffset = .zero
        isDraggingWater = false
        isSoakingWater = false
        waterPulseUp = false
        soakProgress = 0
        soakTimer?.invalidate()
        soakTimer = nil
        washDragOffset = .zero
        isDraggingWashcloth = false
        isScrubbingBurn = false
        washProgress = 0
        washSuds = []
        lastWashPoint = nil
        hasTriggeredWashOnce = false
        wornPPE = []
        isPromptVisible = true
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
        if step == .ivDelivered {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) {
                if currentStep == .ivDelivered {
                    withAnimation(.easeInOut(duration: 0.25)) {
                        currentStep = .chooseTeam
                        isPromptVisible = true
                    }
                }
            }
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
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) {
                if currentStep == .nasalDelivered {
                    withAnimation(.easeInOut(duration: 0.25)) {
                        currentStep = .chooseTeam
                        isPromptVisible = true
                    }
                }
            }
        }
    }

    private func characterChoiceCard(imageName: String, label: String, stageSize: CGSize, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 10) {
                Image(imageName)
                    .resizable()
                    .scaledToFit()
                    .frame(width: stageSize.width * 0.24, height: stageSize.height * 0.54)
                    .shadow(color: Color(hex: "38bdf8").opacity(0.65), radius: 14)
                Text(label)
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 6)
                    .background(
                        LinearGradient(
                            colors: [Color(hex: "7b0050"), Color(hex: "591a3f")],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .clipShape(Capsule())
                    .overlay(Capsule().stroke(Color.white.opacity(0.45), lineWidth: 1.5))
            }
        }
        .buttonStyle(BouncyButtonStyle(scaleAmount: 0.96))
    }

    private func choiceButton(title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 16, weight: .bold, design: .rounded))
                .foregroundColor(Color(hex: "0f172a"))
                .frame(minWidth: 112)
                .padding(.horizontal, 24)
                .padding(.vertical, 13)
                .background(.ultraThinMaterial)
                .background(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0.45),
                            Color(hex: "bddaeb").opacity(0.48),
                            Color(hex: "bddaeb").opacity(0.58)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .clipShape(Capsule())
                .overlay(
                    Capsule().stroke(
                        LinearGradient(
                            colors: [Color.white.opacity(0.88), Color.white.opacity(0.42)],
                            startPoint: .top,
                            endPoint: .bottom
                        ),
                        lineWidth: 1.5
                    )
                )
                .shadow(color: Color.black.opacity(0.20), radius: 12, x: 0, y: 6)
        }
        .buttonStyle(BouncyButtonStyle(scaleAmount: 0.96))
    }

    private func tubMedPlusOverlay(stageSize: CGSize) -> some View {
        let spots: [(CGFloat, CGFloat, Double, String, CGFloat, CGFloat, CGFloat, Double)] = [
            (0.14, 0.35, 0.0, "BurnDressingMedSign3", 34, 10, -12, 0.95),
            (0.19, 0.23, 0.18, "BurnDressingMedSign2", 28, -11, 9, 0.72),
            (0.38, 0.25, 0.34, "BurnDressingMedSign1", 32, 13, -9, 0.88),
            (0.43, 0.38, 0.52, "BurnDressingMedSign2", 28, -12, 11, 0.65),
            (0.13, 0.48, 0.70, "BurnDressingMedSign1", 30, 9, -14, 0.82),
            (0.42, 0.49, 0.88, "BurnDressingMedSign3", 34, -10, 13, 0.96)
        ]
        return ZStack {
            ForEach(0..<spots.count, id: \.self) { idx in
                let spot = spots[idx]
                TubMedPlusBubble(
                    delay: spot.2,
                    imageName: spot.3,
                    size: spot.4,
                    sway1: spot.5,
                    sway2: spot.6,
                    peakOpacity: spot.7
                )
                .position(x: stageSize.width * spot.0, y: stageSize.height * spot.1)
            }
        }
        .allowsHitTesting(false)
    }

    private func bandageCutOverlay(stageSize: CGSize) -> some View {
        let ax = stageSize.width * (797.0 / 1366.0)
        let ay = stageSize.height * (564.0 / 1024.0)
        let bx = stageSize.width * (550.0 / 1366.0)
        let by = stageSize.height * (889.0 / 1024.0)
        let dx = bx - ax
        let dy = by - ay
        let lenSq = dx * dx + dy * dy
        let tipX = stageSize.width * (489.0 / 1366.0)
        let tipY = stageSize.height * (248.0 / 1024.0)

        return ZStack {
            Image("BurnDressingBandageBackground")
                .resizable()
                .frame(width: stageSize.width, height: stageSize.height)
            Image("BurnDressingArmWithBurn")
                .resizable()
                .frame(width: stageSize.width, height: stageSize.height)
            Image("BurnDressingArmWithBandageBits")
                .resizable()
                .frame(width: stageSize.width, height: stageSize.height)
                .opacity(currentStep == .bandageSoak ? max(0, 1.0 - Double(soakProgress)) : 0)
            Image("BurnDressingBandage")
                .resizable()
                .frame(width: stageSize.width, height: stageSize.height)
                .opacity(currentStep == .bandageCut ? 1 : 0)
            Image("BurnDressingArmBandageCut")
                .resizable()
                .frame(width: stageSize.width, height: stageSize.height)
                .opacity(currentStep == .bandageCutDone ? 1 : 0)

            if currentStep == .bandageCut {
                Path { path in
                    path.move(to: CGPoint(x: ax, y: ay))
                    path.addLine(to: CGPoint(x: bx, y: by))
                }
                .stroke(Color.white, style: StrokeStyle(lineWidth: 4.5, lineCap: .round, dash: [10, 10]))
                .shadow(color: Color.black.opacity(0.45), radius: 3)

                if bandageMaxProj >= bandageMinProj {
                    Path { path in
                        path.move(to: CGPoint(x: ax + bandageMinProj * dx, y: ay + bandageMinProj * dy))
                        path.addLine(to: CGPoint(x: ax + bandageMaxProj * dx, y: ay + bandageMaxProj * dy))
                    }
                    .stroke(Color(hex: "38bdf8").opacity(0.85), style: StrokeStyle(lineWidth: 4.5, lineCap: .round))
                }

                Image("BurnDressingScissors")
                    .resizable()
                    .frame(width: stageSize.width, height: stageSize.height)
                    .offset(scissorsOffset)
            }

            if currentStep == .bandageSoak {
                let waterBase = CGPoint(x: stageSize.width * 0.207, y: stageSize.height * 0.455)
                ZStack {
                    Image("BurnDressingWaterDroplet")
                        .resizable()
                        .scaledToFit()
                        .frame(width: stageSize.width * 0.095)
                        .shadow(color: Color(hex: "38bdf8").opacity(0.65), radius: 10)
                        .scaleEffect(isSoakingWater ? (waterPulseUp ? 1.22 : 1.0) : (isDraggingWater ? 1.08 : 1.0))
                        .animation(
                            isSoakingWater
                                ? .easeInOut(duration: 0.325).repeatForever(autoreverses: true)
                                : .easeOut(duration: 0.16),
                            value: waterPulseUp
                        )

                    if isSoakingWater || soakProgress > 0 {
                        ZStack {
                            Circle()
                                .fill(Color.black.opacity(0.55))
                            Circle()
                                .stroke(Color.white.opacity(0.28), lineWidth: 4.5)
                            Circle()
                                .trim(from: 0, to: soakProgress)
                                .stroke(Color(red: 0/255, green: 229/255, blue: 255/255), style: StrokeStyle(lineWidth: 4.5, lineCap: .round))
                                .rotationEffect(.degrees(-90))
                            Text("\(Int(soakProgress * 100))%")
                                .font(.system(size: 11, weight: .heavy))
                                .foregroundColor(.white)
                        }
                        .frame(width: 48, height: 48)
                        .transition(.opacity)
                    }
                }
                .offset(waterDragOffset)
                .position(waterBase)
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { value in
                            isDraggingWater = true
                            waterDragOffset = value.translation
                            let curX = (waterBase.x + value.translation.width) / stageSize.width
                            let curY = (waterBase.y + value.translation.height) / stageSize.height
                            let isOverBurn = (curX >= 0.36 && curX <= 0.62 && curY >= 0.52 && curY <= 0.88)
                            if isOverBurn && soakTimer == nil {
                                isSoakingWater = true
                                waterPulseUp = true
                                soakTimer = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { _ in
                                    soakProgress = min(1.0, soakProgress + (0.05 / 1.8))
                                    if soakProgress >= 1.0 {
                                        soakTimer?.invalidate()
                                        soakTimer = nil
                                        isDraggingWater = false
                                        isSoakingWater = false
                                        waterPulseUp = false
                                        waterDragOffset = .zero
                                        HapticManager.shared.buttonTap()
                                        withAnimation(.easeOut(duration: 0.35)) {
                                            currentStep = .bandageSoakDone
                                            isPromptVisible = true
                                        }
                                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) {
                                            guard currentStep == .bandageSoakDone else { return }
                                            withAnimation(.easeInOut(duration: 0.55)) {
                                                currentStep = .tubRoomClickPt
                                                isPromptVisible = true
                                            }
                                        }
                                    }
                                }
                            } else if !isOverBurn, let t = soakTimer {
                                t.invalidate()
                                soakTimer = nil
                                isSoakingWater = false
                                waterPulseUp = false
                            }
                        }
                        .onEnded { _ in
                            isDraggingWater = false
                            isSoakingWater = false
                            waterPulseUp = false
                            soakTimer?.invalidate()
                            soakTimer = nil
                            if currentStep == .bandageSoak {
                                withAnimation(.easeOut(duration: 0.25)) {
                                    waterDragOffset = .zero
                                    soakProgress = 0
                                }
                            }
                        }
                )
            }
        }
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { value in
                    guard currentStep == .bandageCut else { return }
                    let sx = value.location.x
                    let sy = value.location.y
                    let t = max(0, min(1, ((sx - ax) * dx + (sy - ay) * dy) / lenSq))
                    let px = ax + t * dx
                    let py = ay + t * dy
                    let perpDist = hypot(sx - px, sy - py)
                    if perpDist <= stageSize.width * 0.095 {
                        bandageMinProj = min(bandageMinProj, t)
                        bandageMaxProj = max(bandageMaxProj, t)
                        scissorsOffset = CGSize(width: px - tipX, height: py - tipY)
                        if bandageMaxProj - bandageMinProj >= 0.55 {
                            HapticManager.shared.buttonTap()
                            withAnimation(.easeOut(duration: 0.3)) {
                                currentStep = .bandageCutDone
                                isPromptVisible = true
                            }
                            DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) {
                                guard currentStep == .bandageCutDone else { return }
                                soakTicks = 0
                                waterDragOffset = .zero
                                withAnimation(.easeInOut(duration: 0.4)) {
                                    currentStep = .bandageSoak
                                    isPromptVisible = true
                                }
                            }
                        }
                    }
                }
        )
    }

    private func burnWashOverlay(stageSize: CGSize) -> some View {
        let clothBase = CGPoint(x: stageSize.width * 0.235, y: stageSize.height * 0.24)
        return ZStack {
            Image("BurnDressingBandageBackground")
                .resizable()
                .frame(width: stageSize.width, height: stageSize.height)
            Image("BurnDressingArmWithBurnSplayed")
                .resizable()
                .frame(width: stageSize.width, height: stageSize.height)
                .brightness(Double(washProgress) * 0.06)
                .saturation(1.0 - Double(washProgress) * 0.14)

            ForEach(washSuds) { sud in
                BurnWashSudBubbleView(sud: sud) {
                    washSuds.removeAll { $0.id == sud.id }
                }
            }

            if currentStep == .burnWash {
                ZStack {
                    Image("BurnDressingWashcloth")
                        .resizable()
                        .scaledToFit()
                        .frame(width: stageSize.width * 0.29)
                        .shadow(color: Color(hex: "38bdf8").opacity(isDraggingWashcloth ? 0.9 : 0.65), radius: isDraggingWashcloth ? 16 : 10)
                        .scaleEffect(isDraggingWashcloth ? 1.04 : 1.0)

                    if isScrubbingBurn || washProgress > 0 {
                        ZStack {
                            Circle()
                                .fill(Color.black.opacity(0.55))
                            Circle()
                                .stroke(Color.white.opacity(0.28), lineWidth: 4.5)
                            Circle()
                                .trim(from: 0, to: washProgress)
                                .stroke(Color(red: 0/255, green: 229/255, blue: 255/255), style: StrokeStyle(lineWidth: 4.5, lineCap: .round))
                                .rotationEffect(.degrees(-90))
                            Text("\(Int(washProgress * 100))%")
                                .font(.system(size: 11, weight: .heavy))
                                .foregroundColor(.white)
                        }
                        .frame(width: 48, height: 48)
                        .transition(.opacity)
                    }
                }
                .offset(washDragOffset)
                .position(clothBase)
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { value in
                            isDraggingWashcloth = true
                            washDragOffset = value.translation
                            let curX = (clothBase.x + value.translation.width) / stageSize.width
                            let curY = (clothBase.y + value.translation.height) / stageSize.height
                            let isOverBurn = (curX >= 0.28 && curX <= 0.68 && curY >= 0.44 && curY <= 0.92)
                            isScrubbingBurn = isOverBurn
                            let pt = CGPoint(x: curX, y: curY)
                            if isOverBurn, let prev = lastWashPoint {
                                let distPct = hypot((pt.x - prev.x) * 100, (pt.y - prev.y) * 100)
                                if distPct > 0.25 {
                                    let now = Date()
                                    if now.timeIntervalSince(lastSudTime) >= 0.045 {
                                        lastSudTime = now
                                        for _ in 0..<3 {
                                            let sx = (curX + CGFloat.random(in: -0.055...0.055)) * stageSize.width
                                            let sy = (curY + CGFloat.random(in: -0.045...0.045)) * stageSize.height
                                            washSuds.append(WashSud(x: sx, y: sy, size: CGFloat.random(in: 18...44), isDrip: false))
                                        }
                                        if Double.random(in: 0...1) < 0.78 {
                                            let dx = (curX + CGFloat.random(in: -0.035...0.035)) * stageSize.width
                                            let dy = (curY + CGFloat.random(in: 0.01...0.045)) * stageSize.height
                                            washSuds.append(WashSud(x: dx, y: dy, size: CGFloat.random(in: 10...18), isDrip: true))
                                        }
                                    }
                                    washProgress = min(1.0, washProgress + (distPct / 480.0))
                                    if washProgress >= 1.0 && currentStep == .burnWash {
                                        isDraggingWashcloth = false
                                        isScrubbingBurn = false
                                        HapticManager.shared.buttonTap()
                                        withAnimation(.easeOut(duration: 0.35)) {
                                            currentStep = .burnWashDone
                                            isPromptVisible = true
                                        }
                                        DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) {
                                            guard currentStep == .burnWashDone else { return }
                                            HapticManager.shared.buttonTap()
                                            withAnimation(.easeInOut(duration: 0.6)) {
                                                currentStep = .burnExamined
                                                isPromptVisible = true
                                            }
                                            DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) {
                                                guard currentStep == .burnExamined else { return }
                                                withAnimation(.easeInOut(duration: 0.6)) {
                                                    currentStep = .burnOTROM
                                                    isPromptVisible = true
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                            lastWashPoint = pt
                        }
                        .onEnded { _ in
                            isDraggingWashcloth = false
                            isScrubbingBurn = false
                            lastWashPoint = nil
                            if currentStep == .burnWash {
                                withAnimation(.easeOut(duration: 0.25)) {
                                    washDragOffset = .zero
                                }
                            }
                        }
                )
            }
        }
    }

    private func burnOTROMOverlay(stageSize: CGSize) -> some View {
        let names = ["BurnDressingInTubOTROM1", "BurnDressingInTubOTROMMid", "BurnDressingInTubOTROM2"]
        let seq = [0, 0, 1, 2, 2, 1]
        let activeFrame = seq[otRomFrameIndex % seq.count]
        return ZStack {
            ForEach(0..<names.count, id: \.self) { idx in
                Image(names[idx])
                    .resizable()
                    .frame(width: stageSize.width, height: stageSize.height)
                    .opacity(idx == activeFrame ? 1 : 0)
            }
        }
        .onAppear {
            otRomTimer?.invalidate()
            otRomFrameIndex = 0
            otRomTimer = Timer.scheduledTimer(withTimeInterval: 0.155, repeats: true) { _ in
                if currentStep == .burnOTROM {
                    otRomFrameIndex = (otRomFrameIndex + 1) % 6
                } else {
                    otRomTimer?.invalidate()
                    otRomTimer = nil
                }
            }
        }
        .onDisappear {
            otRomTimer?.invalidate()
            otRomTimer = nil
        }
    }

    private func burnExaminedOverlay(stageSize: CGSize) -> some View {
        let sparkles: [(CGFloat, CGFloat, CGFloat, Double, Double, Color)] = [
            (0.375, 0.480, 0.032, 1.45, 0.00, .white),
            (0.422, 0.472, 0.023, 1.75, 0.35, Color(hex: "fef08a")),
            (0.402, 0.536, 0.028, 1.55, 0.65, .white),
            (0.356, 0.528, 0.021, 1.85, 0.20, Color(hex: "fef9c3")),
            (0.438, 0.514, 0.026, 1.60, 0.90, .white),
            (0.388, 0.456, 0.019, 1.40, 1.10, Color(hex: "fef08a")),
            (0.415, 0.502, 0.020, 1.90, 0.50, .white)
        ]
        return ZStack {
            Image("BurnDressingInTubExamined")
                .resizable()
                .frame(width: stageSize.width, height: stageSize.height)
            ForEach(0..<sparkles.count, id: \.self) { idx in
                let sp = sparkles[idx]
                BurnExamSparkleView(size: stageSize.width * sp.2, duration: sp.3, delay: sp.4, color: sp.5)
                    .position(x: stageSize.width * sp.0, y: stageSize.height * sp.1)
            }
        }
    }

    private func tubAmbientBubblesOverlay(stageSize: CGSize) -> some View {
        let specs: [(CGFloat, CGFloat, CGFloat, Double, CGFloat)] = [
            (0.46, 0.50, 24, 0.0, 10),
            (0.55, 0.48, 30, 0.9, -12),
            (0.63, 0.51, 20, 1.7, 9),
            (0.70, 0.49, 28, 2.5, -10),
            (0.51, 0.52, 22, 3.3, 11)
        ]
        return ZStack {
            ForEach(0..<specs.count, id: \.self) { idx in
                let s = specs[idx]
                TubAmbientBubbleView(size: s.2, delay: s.3, sway: s.4)
                    .position(x: stageSize.width * s.0, y: stageSize.height * s.1)
            }
        }
    }

    private var currentSectionIndex: Int {
        switch currentStep {
        case .intro, .chooseMeds, .dragIV, .dragNasal, .ivDelivered, .nasalSpraying, .nasalDelivered:
            return 0
        case .chooseTeam, .dressingPPE, .ppeComplete:
            return 1
        case .tubRoom, .tubRoomPt, .bandageIntro:
            return 2
        case .bandageCut, .bandageCutDone, .bandageSoak, .bandageSoakDone:
            return 3
        case .tubRoomClickPt:
            return 4
        case .tubRoomChanged, .burnWash, .burnWashDone:
            return 5
        case .burnExamined:
            return 6
        case .burnOTROM:
            return 7
        }
    }

    private var bottomScrubBar: some View {
        let labels = ["Meds", "PPE", "Tub", "Bandage", "Change", "Scrub", "Exam", "OT"]
        let activeIdx = scrubPreviewRatio.map { Int(round($0 * 7.0)) } ?? currentSectionIndex
        let ratio = scrubPreviewRatio ?? (CGFloat(currentSectionIndex) / 7.0)

        return GeometryReader { geo in
            let trackW = max(1, geo.size.width)
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Color.white.opacity(0.22))
                    .frame(height: 6)

                Capsule()
                    .fill(LinearGradient(colors: [Color(hex: "38bdf8"), Color(hex: "7dd3fc")], startPoint: .leading, endPoint: .trailing))
                    .frame(width: trackW * min(1, max(0, ratio)), height: 6)

                HStack {
                    ForEach(0..<labels.count, id: \.self) { idx in
                        Circle()
                            .fill(idx == activeIdx ? Color(hex: "38bdf8") : Color.white.opacity(0.45))
                            .frame(width: idx == activeIdx ? 12 : 10, height: idx == activeIdx ? 12 : 10)
                            .overlay(
                                Text(labels[idx])
                                    .font(.system(size: 10, weight: .bold, design: .rounded))
                                    .foregroundColor(idx == activeIdx ? .white : .white.opacity(0.68))
                                    .fixedSize()
                                    .offset(y: 15)
                            )
                        if idx < labels.count - 1 {
                            Spacer()
                        }
                    }
                }

                Circle()
                    .fill(Color.white)
                    .frame(width: 18, height: 18)
                    .overlay(Circle().stroke(Color(hex: "38bdf8"), lineWidth: 3))
                    .shadow(color: Color(hex: "38bdf8").opacity(0.75), radius: 6)
                    .scaleEffect(scrubPreviewRatio != nil ? 1.2 : 1.0)
                    .offset(x: trackW * min(1, max(0, ratio)) - 9)
            }
            .frame(height: 22)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        scrubPreviewRatio = min(1, max(0, value.location.x / trackW))
                    }
                    .onEnded { value in
                        let finalRatio = min(1, max(0, value.location.x / trackW))
                        let targetIdx = Int(round(finalRatio * 7.0))
                        scrubPreviewRatio = nil
                        jumpToSection(targetIdx)
                    }
            )
        }
        .frame(width: 480, height: 34)
        .padding(.horizontal, 20)
        .padding(.top, 8)
        .padding(.bottom, 10)
        .background(Color(red: 15/255, green: 23/255, blue: 42/255).opacity(0.56))
        .background(.ultraThinMaterial)
        .overlay(Capsule().stroke(Color.white.opacity(0.22), lineWidth: 1))
        .clipShape(Capsule())
    }

    private func jumpToSection(_ idx: Int) {
        HapticManager.shared.lightTap()
        dragOffset = .zero
        ppeDragOffset = .zero
        activeDraggingPPE = nil
        isOverCharacter = false
        showTubMedPluses = false
        bandageMinProj = 1.0
        bandageMaxProj = 0.0
        scissorsOffset = .zero
        waterDragOffset = .zero
        isDraggingWater = false
        isSoakingWater = false
        waterPulseUp = false
        soakProgress = 0
        soakTimer?.invalidate()
        soakTimer = nil
        washDragOffset = .zero
        isDraggingWashcloth = false
        isScrubbingBurn = false
        washProgress = 0
        washSuds = []
        lastWashPoint = nil
        hasTriggeredWashOnce = false
        otRomTimer?.invalidate()
        otRomTimer = nil
        otRomFrameIndex = 0
        wornPPE = []
        isPromptVisible = true

        withAnimation(.easeInOut(duration: 0.25)) {
            switch idx {
            case 0: currentStep = .chooseMeds
            case 1: currentStep = .chooseTeam
            case 2: currentStep = .tubRoomPt
            case 3: currentStep = .bandageCut
            case 4: currentStep = .tubRoomClickPt
            case 5: currentStep = .burnWash
            case 6: currentStep = .burnExamined
            default: currentStep = .burnOTROM
            }
        }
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

private struct TubAmbientBubbleView: View {
    let size: CGFloat
    let delay: Double
    let sway: CGFloat
    @State private var cycleStart: Date? = nil
    @State private var isPopped: Bool = false

    var body: some View {
        TimelineView(.animation) { context in
            let now = context.date
            let elapsed = max(0, now.timeIntervalSince(cycleStart ?? now) - delay)
            let duration = 4.4
            let progress = (elapsed.truncatingRemainder(dividingBy: duration)) / duration
            let riseY = -140.0 * progress
            let swayX = Double(sway) * sin(progress * .pi * 2.0)
            let alpha: Double = {
                if elapsed <= 0 || isPopped { return 0 }
                if progress < 0.14 { return 0.88 * (progress / 0.14) }
                if progress > 0.82 { return 0.88 * max(0, (1.0 - progress) / 0.18) }
                return 0.82
            }()

            Circle()
                .fill(
                    RadialGradient(
                        colors: [Color.white.opacity(0.9), Color(hex: "e0f4ff").opacity(0.45), Color(hex: "bae0f5").opacity(0.28)],
                        center: UnitPoint(x: 0.32, y: 0.28),
                        startRadius: 1,
                        endRadius: size * 0.7
                    )
                )
                .overlay(Circle().stroke(Color.white.opacity(0.82), lineWidth: 1.5))
                .frame(width: size, height: size)
                .scaleEffect(isPopped ? 1.55 : 1.0)
                .opacity(alpha)
                .offset(x: swayX, y: riseY)
                .onTapGesture {
                    guard !isPopped else { return }
                    HapticManager.shared.lightTap()
                    withAnimation(.easeOut(duration: 0.18)) {
                        isPopped = true
                    }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
                        cycleStart = Date()
                        isPopped = false
                    }
                }
        }
        .onAppear {
            if cycleStart == nil {
                cycleStart = Date()
            }
        }
    }
}

private struct TubMedPlusBubble: View {
    let delay: Double
    let imageName: String
    let size: CGFloat
    let sway1: CGFloat
    let sway2: CGFloat
    let peakOpacity: Double
    @State private var startDate: Date? = nil

    var body: some View {
        TimelineView(.animation) { context in
            let elapsed = max(0, context.date.timeIntervalSince(startDate ?? context.date) - delay)
            let duration = 1.55
            let t = min(1.0, elapsed / duration)
            let riseY = -80.0 * (1.0 - pow(1.0 - t, 2.0))
            let swayX = Double(sway1) * sin(t * .pi * 2.0)
            let alpha: Double = {
                if elapsed <= 0 || t >= 1.0 { return 0 }
                if t < 0.2 { return peakOpacity * (t / 0.2) }
                return peakOpacity * (1.0 - (t - 0.2) / 0.8)
            }()
            let scale = t < 0.2 ? (0.65 + 0.35 * (t / 0.2)) : (1.0 - 0.22 * ((t - 0.2) / 0.8))

            Image(imageName)
                .resizable()
                .scaledToFit()
                .frame(width: size, height: size)
                .shadow(color: Color.red.opacity(0.28), radius: 4)
                .offset(x: swayX, y: riseY)
                .opacity(alpha)
                .scaleEffect(scale)
        }
        .onAppear {
            if startDate == nil {
                startDate = Date()
            }
        }
    }
}

private struct BurnWashSudBubbleView: View {
    let sud: BurnDressingProcedureView.WashSud
    let onFinish: () -> Void
    @State private var startDate: Date? = nil
    @State private var isPopped: Bool = false
    @State private var driftX: CGFloat = CGFloat.random(in: -22...22)
    @State private var driftY: CGFloat = CGFloat.random(in: -18...12)

    var body: some View {
        TimelineView(.animation) { context in
            let now = context.date
            let elapsed = max(0, now.timeIntervalSince(startDate ?? now))
            let duration = sud.isDrip ? 1.85 : 1.75
            let t = min(1.0, elapsed / duration)
            let swirl = CGFloat(sin(t * .pi * 2.5)) * (sud.isDrip ? 6.0 : 10.0)
            let dx = sud.isDrip ? (-58.0 * CGFloat(pow(t, 1.2)) + swirl) : (driftX * CGFloat(t) + swirl)
            let dy = sud.isDrip ? (110.0 * CGFloat(pow(t, 1.45))) : (driftY * CGFloat(t))
            let alpha: Double = isPopped ? 0 : (t < 0.14 ? (t / 0.14) * 0.92 : max(0, 1.0 - max(0, t - 0.55) / 0.45) * 0.92)
            let scale: CGFloat = isPopped ? 1.4 : (t < 0.15 ? 0.35 + 0.65 * CGFloat(t / 0.15) : 1.0 + 0.15 * CGFloat(t))

            ZStack {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [Color.white.opacity(0.96), Color(hex: "e0f7ff").opacity(0.75), Color(hex: "bae6fd").opacity(0.32)],
                            center: UnitPoint(x: 0.32, y: 0.30),
                            startRadius: 1,
                            endRadius: sud.size * 0.7
                        )
                    )
                    .overlay(Circle().stroke(Color.white.opacity(0.82), lineWidth: 1.1))
                Circle()
                    .fill(Color.white.opacity(0.9))
                    .frame(width: sud.size * 0.24, height: sud.size * 0.14)
                    .offset(x: -sud.size * 0.18, y: -sud.size * 0.2)
            }
            .frame(width: sud.size, height: sud.isDrip ? sud.size * 1.4 : sud.size)
            .scaleEffect(scale)
            .offset(x: dx, y: dy)
            .opacity(alpha)
            .position(x: sud.x, y: sud.y)
            .onTapGesture {
                if !sud.isDrip && !isPopped {
                    isPopped = true
                    HapticManager.shared.lightTap()
                    onFinish()
                }
            }
        }
        .onAppear {
            if startDate == nil {
                startDate = Date()
                DispatchQueue.main.asyncAfter(deadline: .now() + (sud.isDrip ? 1.9 : 1.8)) {
                    onFinish()
                }
            }
        }
    }
}

private struct BurnExamSparkleView: View {
    let size: CGFloat
    let duration: Double
    let delay: Double
    let color: Color
    @State private var twinkle: Bool = false

    var body: some View {
        BurnFourPointStarShape()
            .fill(color)
            .frame(width: size, height: size)
            .shadow(color: Color.white.opacity(0.95), radius: 5)
            .shadow(color: Color(hex: "fef08a").opacity(0.85), radius: 9)
            .scaleEffect(twinkle ? 1.15 : 0.35)
            .rotationEffect(.degrees(twinkle ? 22 : 0))
            .opacity(twinkle ? 1.0 : 0.15)
            .onAppear {
                DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                    withAnimation(.easeInOut(duration: duration / 2.0).repeatForever(autoreverses: true)) {
                        twinkle = true
                    }
                }
            }
    }
}

private struct BurnFourPointStarShape: Shape {
    func path(in rect: CGRect) -> Path {
        let cx = rect.midX
        let cy = rect.midY
        let rx = rect.width * 0.5
        let ry = rect.height * 0.5
        let ix = rect.width * 0.1
        let iy = rect.height * 0.1
        var p = Path()
        p.move(to: CGPoint(x: cx, y: cy - ry))
        p.addLine(to: CGPoint(x: cx + ix, y: cy - iy))
        p.addLine(to: CGPoint(x: cx + rx, y: cy))
        p.addLine(to: CGPoint(x: cx + ix, y: cy + iy))
        p.addLine(to: CGPoint(x: cx, y: cy + ry))
        p.addLine(to: CGPoint(x: cx - ix, y: cy + iy))
        p.addLine(to: CGPoint(x: cx - rx, y: cy))
        p.addLine(to: CGPoint(x: cx - ix, y: cy - iy))
        p.closeSubpath()
        return p
    }
}
