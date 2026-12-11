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
        case tubRoomClickPt
        case tubRoomChanged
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

    public init(onDismiss: @escaping () -> Void, onBackToHome: (() -> Void)? = nil) {
        self.onDismiss = onDismiss
        self.onBackToHome = onBackToHome
    }

    private var isChangingRoomPhase: Bool {
        currentStep == .chooseTeam || currentStep == .dressingPPE || currentStep == .ppeComplete
    }

    private var isTubRoomPhase: Bool {
        currentStep == .tubRoom || currentStep == .tubRoomPt || currentStep == .tubRoomClickPt || currentStep == .tubRoomChanged
    }

    private var ambientBackdropImageName: String {
        if currentStep == .tubRoomChanged {
            return "BurnDressingInTub"
        } else if currentStep == .tubRoomPt || currentStep == .tubRoomClickPt {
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
        case .tubRoomClickPt:
            return "Click on the patient to help them change out of their clothing and bandages!"
        case .tubRoomChanged:
            return "Great job! Our patient is changed and ready in the tub."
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
                        Image("BurnDressingTubRoom")
                            .resizable()
                            .frame(width: stageSize.width, height: stageSize.height)
                        Image("BurnDressingTubRoomWithPt")
                            .resizable()
                            .frame(width: stageSize.width, height: stageSize.height)
                            .opacity(currentStep == .tubRoomPt || currentStep == .tubRoomClickPt || currentStep == .tubRoomChanged ? 1 : 0)
                            .animation(.easeInOut(duration: 1.1), value: currentStep)
                        Image("BurnDressingInTub")
                            .resizable()
                            .frame(width: stageSize.width, height: stageSize.height)
                            .opacity(currentStep == .tubRoomChanged ? 1 : 0)
                            .animation(.easeInOut(duration: 0.85), value: currentStep)

                        if showTubMedPluses {
                            tubMedPlusOverlay(stageSize: stageSize)
                        }

                        if currentStep == .tubRoomChanged {
                            tubAmbientBubblesOverlay(stageSize: stageSize)
                        }

                        if currentStep == .tubRoomClickPt {
                            Button(action: {
                                HapticManager.shared.buttonTap()
                                withAnimation(.easeInOut(duration: 0.85)) {
                                    currentStep = .tubRoomChanged
                                    isPromptVisible = true
                                }
                            }) {
                                Color.clear
                                    .contentShape(Rectangle())
                            }
                            .frame(width: stageSize.width * 0.24, height: stageSize.height * 0.38)
                            .position(x: stageSize.width * 0.32, y: stageSize.height * 0.43)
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
        let info: (img: String, x: CGFloat, y: CGFloat, w: CGFloat) = {
            switch item {
            case .hat: return ("BurnDressingPPEHairNet", 0.148, 0.27, 0.135)
            case .mask: return ("BurnDressingPPEMask", 0.145, 0.63, 0.14)
            case .gown: return ("BurnDressingPPEGown", 0.852, 0.27, 0.135)
            case .gloves: return ("BurnDressingPPEGloves", 0.845, 0.65, 0.14)
            }
        }()
        let isDraggingThis = activeDraggingPPE == item
        let basePos = CGPoint(x: stageSize.width * info.x, y: stageSize.height * info.y)

        Image(info.img)
            .resizable()
            .scaledToFit()
            .frame(width: stageSize.width * info.w)
            .scaleEffect(isDraggingThis ? 1.06 : 1.0)
            .shadow(color: Color(hex: "38bdf8").opacity(isDraggingThis ? 1.0 : 0.85), radius: isDraggingThis ? 18 : 12)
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
                                currentStep = .tubRoomClickPt
                                isPromptVisible = true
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
