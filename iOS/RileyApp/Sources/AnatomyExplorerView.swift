import SwiftUI
import AVFoundation
#if canImport(UIKit)
import UIKit
#endif

private final class AnatomyAlphaHitCache {
    static let shared = AnatomyAlphaHitCache()
    private var cache: [String: (width: Int, height: Int, alpha: [UInt8])] = [:]

    func sampleAlpha(imageName: String, u: CGFloat, v: CGFloat) -> UInt8 {
        guard u >= 0, u <= 1, v >= 0, v <= 1 else { return 0 }
        guard let entry = mask(for: imageName) else { return 255 }
        let ix = min(entry.width - 1, max(0, Int(u * CGFloat(entry.width))))
        let iy = min(entry.height - 1, max(0, Int(v * CGFloat(entry.height))))
        return entry.alpha[iy * entry.width + ix]
    }

    private func mask(for imageName: String) -> (width: Int, height: Int, alpha: [UInt8])? {
        if let existing = cache[imageName] { return existing }
        #if canImport(UIKit)
        guard let uiImage = UIImage(named: imageName), let cgImage = uiImage.cgImage else {
            return nil
        }
        let size = 96
        var alphaBytes = [UInt8](repeating: 0, count: size * size)
        guard let ctx = CGContext(
            data: &alphaBytes,
            width: size,
            height: size,
            bitsPerComponent: 8,
            bytesPerRow: size,
            space: CGColorSpaceCreateDeviceGray(),
            bitmapInfo: CGImageAlphaInfo.alphaOnly.rawValue
        ) else {
            return nil
        }
        ctx.interpolationQuality = .medium
        ctx.draw(cgImage, in: CGRect(x: 0, y: 0, width: size, height: size))
        let entry = (width: size, height: size, alpha: alphaBytes)
        cache[imageName] = entry
        return entry
        #else
        return nil
        #endif
    }
}

public struct AnatomicalOrganItem: Identifiable {
    public let id: String
    public let name: String
    public let left: CGFloat
    public let top: CGFloat
    public let width: CGFloat
    public let height: CGFloat
    public let zIndex: Double
    public let imageName: String

    public init(id: String, name: String, left: CGFloat, top: CGFloat, width: CGFloat, height: CGFloat, zIndex: Double, imageName: String) {
        self.id = id
        self.name = name
        self.left = left
        self.top = top
        self.width = width
        self.height = height
        self.zIndex = zIndex
        self.imageName = imageName
    }
}

public struct AnatomicalBoneItem: Identifiable {
    public let id: String
    public let name: String
    public let left: CGFloat
    public let top: CGFloat
    public let width: CGFloat
    public let height: CGFloat
    public let zIndex: Double
    public let imageName: String

    public init(id: String, name: String, left: CGFloat, top: CGFloat, width: CGFloat, height: CGFloat, zIndex: Double, imageName: String) {
        self.id = id
        self.name = name
        self.left = left
        self.top = top
        self.width = width
        self.height = height
        self.zIndex = zIndex
        self.imageName = imageName
    }
}

public struct AnatomicalBonePiece: Identifiable {
    public let id: String
    public let parentBoneId: String
    public let name: String
    public let x: CGFloat
    public let y: CGFloat
    public let width: CGFloat
    public let height: CGFloat
    public let rotationAngle: Double
    public let zIndex: Double
    public let imageName: String

    public init(id: String, parentBoneId: String, name: String, x: CGFloat, y: CGFloat, width: CGFloat, height: CGFloat, rotationAngle: Double, zIndex: Double, imageName: String) {
        self.id = id
        self.parentBoneId = parentBoneId
        self.name = name
        self.x = x
        self.y = y
        self.width = width
        self.height = height
        self.rotationAngle = rotationAngle
        self.zIndex = zIndex
        self.imageName = imageName
    }
}

public struct AnatomicalMuscleGroupPiece: Identifiable {
    public let id: String
    public let groupId: String
    public let name: String
    public let left: CGFloat
    public let top: CGFloat
    public let width: CGFloat
    public let height: CGFloat
    public let zIndex: Double
    public let imageName: String

    public init(id: String, groupId: String, name: String, left: CGFloat, top: CGFloat, width: CGFloat, height: CGFloat, zIndex: Double, imageName: String) {
        self.id = id
        self.groupId = groupId
        self.name = name
        self.left = left
        self.top = top
        self.width = width
        self.height = height
        self.zIndex = zIndex
        self.imageName = imageName
    }
}

public struct OrganStudioItem: Identifiable, Equatable {
    public let id: String
    public let name: String
    public let isDual: Bool
    public let imageNames: [String]
    public let labels: [String]

    public init(id: String, name: String, isDual: Bool, imageNames: [String], labels: [String]) {
        self.id = id
        self.name = name
        self.isDual = isDual
        self.imageNames = imageNames
        self.labels = labels
    }
}

public enum StudioColor: String, CaseIterable, Equatable {
    case yellow = "Yellow"
    case lime = "Lime"
    case green = "Green"
    case teal = "Teal"
    case blue = "Blue"
    case indigo = "Indigo"
    case purple = "Purple"
    case magenta = "Magenta"
    case red = "Red"
    case orangeRed = "OrangeRed"
    case orange = "Orange"
    case amber = "Amber"
    
    public var hex: String {
        switch self {
        case .yellow: return "fff300"
        case .lime: return "9ec536"
        case .green: return "4eaf43"
        case .teal: return "00a289"
        case .blue: return "0172bb"
        case .indigo: return "3d5eac"
        case .purple: return "702c90"
        case .magenta: return "b6207e"
        case .red: return "ef1c26"
        case .orangeRed: return "f15b22"
        case .orange: return "f9931d"
        case .amber: return "ffc20f"
        }
    }
}

public enum StudioTool: String, CaseIterable, Equatable {
    case pencil = "pencil"
    case marker = "marker"
    case paint = "paint"
}

public struct AnatomyExplorerView: View {
    public var onBackToHome: () -> Void
    public var onSettingsTapped: () -> Void
    
    // Animation states
    @State private var isLowered = false
    @State private var isRisingUp = false
    @State private var litBulbs: Set<Int> = []
    @State private var flickeringBulbs: Set<Int> = []
    @State private var isMarqueeChasing = false
    @State private var isParting = false
    @State private var curtainsCleared = false
    @State private var curtainBackdropOpacity: Double = 1.0
    @State private var curtainClosedOpacity: Double = 1.0
    @State private var curtainPartedOpacity: Double = 0.0
    @State private var vignetteOpacity: Double = 1.0
    @State private var isPromptVisible = false
    @State private var chasePhase = 0
    @State private var chaseTimer: Timer? = nil
    @State private var pendingWorkItems: [DispatchWorkItem] = []
    @State private var selectedCharacter: String? = nil
    @State private var isConfirmed = false
    @State private var isMagnifierActive = false
    @State private var magnifierOffset: CGSize = .zero
    @State private var magnifierBaseOffset: CGSize = .zero
    @State private var magnifierTiltAngle: Angle = .zero
    @State private var magnifierDragAnchor: UnitPoint = .center
    @State private var lastDragLocationX: CGFloat = 0
    @State private var isDraggingMagnifier = false
    @State private var isMagnifierOverCharacter = false
    @State private var isSystemSelectionSecondary = false
    @State private var selectedSystemId: String? = nil
    @State private var skinToneProgress: CGFloat = 0.50
    @State private var hasInteractedWithSkinTone = false
    @State private var isDraggingSkinTone = false
    @State private var selectedOrganId: String? = nil
    @State private var selectedBoneId: String? = nil
    @State private var selectedMuscleId: String? = nil
    @State private var activeStudioOrgan: OrganStudioItem? = nil
    @State private var selectedStudioColor: StudioColor = .blue
    @State private var selectedStudioTool: StudioTool = .pencil
    @State private var studioStrokeWidth: CGFloat = 4.5
    @State private var isColorPickerOpen: Bool = false
    @AppStorage("riley_sound_effects") private var soundEffectsEnabled: Bool = true
    
    // Studio Drawing State
    public struct StudioDrawingStroke: Identifiable {
        public let id = UUID()
        public let tool: StudioTool
        public let color: StudioColor
        public let lineWidth: CGFloat
        public var points: [CGPoint]
        
        public init(tool: StudioTool, color: StudioColor, lineWidth: CGFloat = 4.5, points: [CGPoint]) {
            self.tool = tool
            self.color = color
            self.lineWidth = lineWidth
            self.points = points
        }
    }
    
    @State private var studioStrokes: [StudioDrawingStroke] = []
    @State private var currentStroke: StudioDrawingStroke? = nil
    private let speechSynthesizer = AVSpeechSynthesizer()

    private let frontalOrgans: [AnatomicalOrganItem] = [
        AnatomicalOrganItem(id: "lungs", name: "Lungs", left: 0.0105, top: 0.2944, width: 0.9832, height: 0.3215, zIndex: 1, imageName: "AnatomyOrganLungs"),
        AnatomicalOrganItem(id: "intestines", name: "Intestines", left: 0.0000, top: 0.6260, width: 0.9539, height: 0.3171, zIndex: 2, imageName: "AnatomyOrganIntestines"),
        AnatomicalOrganItem(id: "stomach", name: "Stomach", left: 0.3600, top: 0.5980, width: 0.5600, height: 0.1580, zIndex: 3, imageName: "AnatomyOrganStomach"),
        AnatomicalOrganItem(id: "kidneys", name: "Kidneys", left: 0.1195, top: 0.6639, width: 0.7484, height: 0.1301, zIndex: 4, imageName: "AnatomyOrganKidneys"),
        AnatomicalOrganItem(id: "liver", name: "Liver", left: 0.1363, top: 0.5395, width: 0.7400, height: 0.1522, zIndex: 5, imageName: "AnatomyOrganLiver"),
        AnatomicalOrganItem(id: "heart", name: "Heart", left: 0.4507, top: 0.4043, width: 0.3774, height: 0.1541, zIndex: 6, imageName: "AnatomyOrganHeart"),
        AnatomicalOrganItem(id: "thyroid", name: "Thyroid", left: 0.3690, top: 0.2293, width: 0.2704, height: 0.0878, zIndex: 7, imageName: "AnatomyOrganThyroid"),
        AnatomicalOrganItem(id: "bladder", name: "Bladder", left: 0.2746, top: 0.8351, width: 0.4654, height: 0.1636, zIndex: 8, imageName: "AnatomyOrganBladder"),
        AnatomicalOrganItem(id: "brain", name: "Brain", left: 0.1782, top: 0.0000, width: 0.6478, height: 0.1889, zIndex: 9, imageName: "AnatomyOrganBrain")
    ]

    private let sideOrgans: [AnatomicalOrganItem] = [
        AnatomicalOrganItem(id: "lung", name: "Lungs", left: 0.0000, top: 0.2946, width: 0.9868, height: 0.3109, zIndex: 1, imageName: "AnatomyOrganLungSide"),
        AnatomicalOrganItem(id: "intestines", name: "Intestines", left: 0.0528, top: 0.6814, width: 0.9472, height: 0.3023, zIndex: 2, imageName: "AnatomyOrganIntestinesSide"),
        AnatomicalOrganItem(id: "stomach", name: "Stomach", left: 0.3250, top: 0.5520, width: 0.6200, height: 0.1620, zIndex: 3, imageName: "AnatomyOrganStomachSide"),
        AnatomicalOrganItem(id: "kidneys", name: "Kidneys", left: 0.1320, top: 0.7111, width: 0.7987, height: 0.1334, zIndex: 4, imageName: "AnatomyOrganKidneysSide"),
        AnatomicalOrganItem(id: "liver", name: "Liver", left: 0.1122, top: 0.5566, width: 0.6964, height: 0.1392, zIndex: 5, imageName: "AnatomyOrganLiverSide"),
        AnatomicalOrganItem(id: "heart", name: "Heart", left: 0.4488, top: 0.4155, width: 0.3927, height: 0.1555, zIndex: 6, imageName: "AnatomyOrganHeartSide"),
        AnatomicalOrganItem(id: "thyroid", name: "Thyroid", left: 0.3597, top: 0.2486, width: 0.2541, height: 0.0787, zIndex: 7, imageName: "AnatomyOrganThyroidSide"),
        AnatomicalOrganItem(id: "bladder", name: "Bladder", left: 0.3168, top: 0.8541, width: 0.4257, height: 0.1459, zIndex: 8, imageName: "AnatomyOrganBladderSide"),
        AnatomicalOrganItem(id: "brain", name: "Brain", left: 0.1992, top: 0.0000, width: 0.7063, height: 0.1891, zIndex: 9, imageName: "AnatomyOrganBrainSide")
    ]

    private let bones: [AnatomicalBoneItem] = [
        AnatomicalBoneItem(id: "skull", name: "Skull", left: 0.3698, top: 0.0000, width: 0.2616, height: 0.1615, zIndex: 10, imageName: "AnatomyBoneSkull"),
        AnatomicalBoneItem(id: "spine", name: "Spine", left: 0.4542, top: 0.1544, width: 0.0904, height: 0.3024, zIndex: 1, imageName: "AnatomyBoneSpine"),
        AnatomicalBoneItem(id: "ribcage", name: "Ribcage", left: 0.2782, top: 0.1893, width: 0.4435, height: 0.1917, zIndex: 5, imageName: "AnatomyBoneRibcage"),
        AnatomicalBoneItem(id: "humerus", name: "Humerus", left: 0.1641, top: 0.2178, width: 0.6694, height: 0.1793, zIndex: 4, imageName: "AnatomyBoneHumerus"),
        AnatomicalBoneItem(id: "radius_ulna", name: "Radius and Ulna", left: 0.0713, top: 0.3882, width: 0.8573, height: 0.1663, zIndex: 6, imageName: "AnatomyBoneRadiusUlna"),
        AnatomicalBoneItem(id: "hands", name: "Hands", left: 0.0000, top: 0.5456, width: 1.0000, height: 0.1201, zIndex: 7, imageName: "AnatomyBoneHands"),
        AnatomicalBoneItem(id: "pelvis", name: "Pelvis", left: 0.3151, top: 0.4249, width: 0.3698, height: 0.1296, zIndex: 3, imageName: "AnatomyBonePelvis"),
        AnatomicalBoneItem(id: "femur", name: "Femur", left: 0.2913, top: 0.5148, width: 0.4162, height: 0.2272, zIndex: 2, imageName: "AnatomyBoneFemur"),
        AnatomicalBoneItem(id: "fibula_tibia", name: "Tibia and Fibula", left: 0.3032, top: 0.7367, width: 0.3936, height: 0.1994, zIndex: 8, imageName: "AnatomyBoneFibulaTibia"),
        AnatomicalBoneItem(id: "feet", name: "Feet", left: 0.1807, top: 0.9219, width: 0.6385, height: 0.0781, zIndex: 9, imageName: "AnatomyBoneFeet")
    ]
    
    // 36 clockwise bulb coordinate percentages (in 1366x1024 coordinate space)
    private let bulbCoords: [(x: CGFloat, y: CGFloat)] = [
        // Top row (left to right)
        (0.2005, 0.2545), (0.2483, 0.2441), (0.3026, 0.2421), (0.3586, 0.2447),
        (0.4204, 0.2445), (0.4761, 0.2452), (0.5286, 0.2443), (0.5799, 0.2457),
        (0.6403, 0.2479), (0.6944, 0.2462), (0.7479, 0.2453), (0.8001, 0.2552),
        // Right column (top to bottom)
        (0.8121, 0.3234), (0.8125, 0.3952), (0.8137, 0.4637), (0.8122, 0.5354),
        (0.8133, 0.6041), (0.8129, 0.6769),
        // Bottom row (right to left)
        (0.8014, 0.7483), (0.7496, 0.7584), (0.6949, 0.7577), (0.6413, 0.7566),
        (0.5847, 0.7552), (0.5294, 0.7575), (0.4731, 0.7573), (0.4185, 0.7571),
        (0.3622, 0.7567), (0.3067, 0.7548), (0.2523, 0.7575), (0.2010, 0.7477),
        // Left column (bottom to top)
        (0.1887, 0.6760), (0.1886, 0.6037), (0.1897, 0.5336), (0.1892, 0.4628),
        (0.1892, 0.3942), (0.1894, 0.3219)
    ]
    
    public init(onBackToHome: @escaping () -> Void, onSettingsTapped: @escaping () -> Void) {
        self.onBackToHome = onBackToHome
        self.onSettingsTapped = onSettingsTapped
    }
    
    public var body: some View {
        GeometryReader { proxy in
            let isLandscape = proxy.size.width > proxy.size.height
            let signWidth = min(proxy.size.width * (isLandscape ? 0.82 : 0.94), 860)
            let signHeight = signWidth * (1024.0 / 1366.0)
            
            ZStack {
                // 1. Revealed Stage Layer Underneath Curtains (Matching Screenshot)
                ZStack {
                    Image("AnatomyBG1")
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(width: proxy.size.width, height: proxy.size.height)
                        .clipped()
                    
                    // Overhead Theatrical Follow Spotlight Cone (Layered under characters)
                    if let char = selectedCharacter {
                        Image("AnatomySpotlightCone")
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .frame(width: proxy.size.width * 0.44)
                            .position(
                                x: characterCenterX(for: char, in: proxy.size.width),
                                y: proxy.size.height * 0.44
                            )
                            .blendMode(.screen)
                            .opacity(isConfirmed ? 0.82 : 0.78)
                            .animation(.spring(response: 0.42, dampingFraction: 0.82), value: char)
                            .allowsHitTesting(false)
                    }
                    
                    // Theatrical Floor Glow Pool (Layered under characters)
                    if let char = selectedCharacter {
                        Ellipse()
                            .fill(
                                RadialGradient(
                                    colors: [
                                        Color(hex: "fff8c8").opacity(0.65),
                                        Color(hex: "ffd764").opacity(0.35),
                                        Color.clear
                                    ],
                                    center: .center,
                                    startRadius: 4,
                                    endRadius: 75
                                )
                            )
                            .frame(width: proxy.size.width * 0.17, height: proxy.size.height * 0.058)
                            .position(
                                x: characterCenterX(for: char, in: proxy.size.width),
                                y: proxy.size.height * 0.85
                            )
                            .blendMode(.screen)
                            .animation(.spring(response: 0.42, dampingFraction: 0.82), value: char)
                    }
                    
                    // 4 Character Silhouette Layers (Always 100% Opaque)
                    characterLayer("AnatomyOlderBoy", charId: "older-boy", proxy: proxy)
                    characterLayer("AnatomyYoungerBoy", charId: "younger-boy", proxy: proxy)
                    characterLayer("AnatomyOlderGirl", charId: "older-girl", proxy: proxy)
                    characterLayer("AnatomyYoungerGirl", charId: "younger-girl", proxy: proxy)
                    
                    // Ambient Stage Dimmer (Darkens the rest of the stage outside the spotlight cone in a conical shape)
                    if let char = selectedCharacter {
                        Color(hex: "04030e").opacity(0.46)
                            .mask(
                                StageDimmerConeMask(centerX: characterCenterX(for: char, in: proxy.size.width))
                                    .fill(style: FillStyle(eoFill: true))
                                    .blur(radius: 14)
                            )
                            .animation(.spring(response: 0.42, dampingFraction: 0.82), value: char)
                            .allowsHitTesting(false)
                    }
                    
                    // Hitboxes for Interactive Selection
                    if areCharactersInteractive {
                        characterHitboxes(proxy: proxy)
                    }
                }
                .zIndex(1)
                .opacity(isConfirmed ? 0 : 1)
                .allowsHitTesting(!isConfirmed)
                
                // 1b. Dedicated Anatomy Exploration View (Revealed Upon 2nd Tap Confirmation)
                if isConfirmed, let char = selectedCharacter {
                    explorationDetailView(for: char, proxy: proxy)
                        .zIndex(2)
                        .transition(.opacity.combined(with: .scale(scale: 0.97)))
                }
                
                // 1c. Dedicated Organ Illustration Studio View (Revealed Upon 2nd Organ Tap)
                if let studio = activeStudioOrgan {
                    studioDetailView(proxy: proxy, studio: studio)
                        .zIndex(50)
                        .transition(.opacity.combined(with: .scale(scale: 0.96)))
                }
                
                // 2. Dual Curtains Assembly (Parting Outward on Reveal - Slower Pacing)
                if !curtainsCleared {
                    ZStack {
                        // Static Backdrop prevents subpixel seam prior to parting
                        Image("AnatomyCurtainBG")
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                            .frame(width: proxy.size.width, height: proxy.size.height)
                            .clipped()
                            .opacity(curtainBackdropOpacity)
                        
                        // Left Curtain Panel
                        ZStack {
                            Image("AnatomyCurtainClosedLeft")
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                                .frame(width: proxy.size.width, height: proxy.size.height)
                                .clipped()
                                .opacity(curtainClosedOpacity)
                            
                            Image("AnatomyCurtainPartingLeft")
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                                .frame(width: proxy.size.width, height: proxy.size.height)
                                .clipped()
                                .opacity(curtainPartedOpacity)
                        }
                        .offset(x: isParting ? -proxy.size.width * 1.05 : 0)
                        
                        // Right Curtain Panel
                        ZStack {
                            Image("AnatomyCurtainClosedRight")
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                                .frame(width: proxy.size.width, height: proxy.size.height)
                                .clipped()
                                .opacity(curtainClosedOpacity)
                            
                            Image("AnatomyCurtainPartingRight")
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                                .frame(width: proxy.size.width, height: proxy.size.height)
                                .clipped()
                                .opacity(curtainPartedOpacity)
                        }
                        .offset(x: isParting ? proxy.size.width * 1.05 : 0)
                    }
                    .zIndex(2)
                    .allowsHitTesting(false)
                }
                
                // 3. Vignette & Ambient Light Overlay (Fades out when scene transitions to remove dim borders)
                if vignetteOpacity > 0 {
                    RadialGradient(
                        gradient: Gradient(colors: [
                            Color.white.opacity(0.08),
                            Color(hex: "140826").opacity(0.45),
                            Color(hex: "0a0414").opacity(0.85)
                        ]),
                        center: .center,
                        startRadius: 50,
                        endRadius: max(proxy.size.width, proxy.size.height) * 0.75
                    )
                    .opacity(vignetteOpacity)
                    .allowsHitTesting(false)
                    .zIndex(3)
                }
                
                VStack(spacing: 0) {
                    // Top Header Bar matching Home screen
                    HomeHeaderView(
                        availableWidth: proxy.size.width,
                        availableHeight: proxy.size.height,
                        safeAreaTop: proxy.safeAreaInsets.top,
                        showBackButton: true,
                        showHomeButton: true,
                        showSettingsButton: true,
                        onBackTapped: {
                            HapticManager.shared.lightTap()
                            if activeStudioOrgan != nil {
                                withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                                    activeStudioOrgan = nil
                                }
                            } else if isConfirmed {
                                withAnimation(.spring(response: 0.38, dampingFraction: 0.75)) {
                                    isConfirmed = false
                                    selectedCharacter = nil
                                    magnifierOffset = .zero
                                    magnifierBaseOffset = .zero
                                    isMagnifierOverCharacter = false
                                    selectedSystemId = nil
                                    isSystemSelectionSecondary = false
                                    selectedOrganId = nil
                                    selectedBoneId = nil
                                    selectedMuscleId = nil
                                }
                            } else {
                                onBackToHome()
                            }
                        },
                        onHomeTapped: {
                            HapticManager.shared.lightTap()
                            onBackToHome()
                        },
                        onSettingsTapped: {
                            HapticManager.shared.buttonTap()
                            onSettingsTapped()
                        }
                    )
                    .zIndex(10)
                    
                    // Main Theatrical Stage Area
                    ZStack {
                        // Theatrical Sign Assembly (Suspended Cables Layered Behind Sign)
                        signAssembly(width: signWidth, height: signHeight)
                            .offset(y: signVerticalOffset(in: proxy.size.height))
                            .animation(.spring(response: 1.4, dampingFraction: 0.82), value: isLowered)
                            .animation(.easeInOut(duration: 2.8), value: isRisingUp)
                            .allowsHitTesting(isLowered && !isRisingUp)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .zIndex(4)
                    .allowsHitTesting(isLowered && !isRisingUp)
                }
                
                // 5. Accessible Bottom Character Selection & Studio Prompt Banner (Full-Width Horizontal Banner)
                if (isPromptVisible && !isConfirmed) || isConfirmed || activeStudioOrgan != nil {
                    bottomPromptBar
                        .transition(.asymmetric(
                            insertion: .opacity.combined(with: .move(edge: .bottom)),
                            removal: .opacity
                        ))
                        .zIndex(activeStudioOrgan != nil ? 60 : 5)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
                        .allowsHitTesting(selectedCharacter != nil && !isConfirmed)
                }

                // 6. Skip Intro Button (Visible while curtains / sign intro is active)
                if !curtainsCleared && !isConfirmed && activeStudioOrgan == nil {
                    Button(action: {
                        skipAnimationSequence()
                    }) {
                        Text("Skip")
                            .font(.system(size: 13.5, weight: .semibold, design: .rounded))
                            .foregroundColor(.white)
                            .padding(.horizontal, 18)
                            .padding(.vertical, 8)
                            .background(
                                Capsule()
                                    .fill(Color(red: 15/255, green: 23/255, blue: 42/255).opacity(0.55))
                                    .background(.ultraThinMaterial, in: Capsule())
                            )
                            .overlay(
                                Capsule()
                                    .stroke(Color.white.opacity(0.45), lineWidth: 1)
                            )
                            .shadow(color: Color.black.opacity(0.35), radius: 8, y: 3)
                    }
                    .buttonStyle(PlainButtonStyle())
                    .padding(.trailing, max(proxy.safeAreaInsets.trailing, 18) + 16)
                    .padding(.bottom, isPromptVisible ? 70 : (max(proxy.safeAreaInsets.bottom, 18) + 16))
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                    .zIndex(40)
                    .transition(.opacity)
                }
            }
        }
        .ignoresSafeArea(.all)
        .onAppear {
            startAnimationSequence()
        }
        .onDisappear {
            cancelPendingSequence()
            stopChaseTimer()
        }
    }
    
    private func signVerticalOffset(in screenHeight: CGFloat) -> CGFloat {
        if isRisingUp {
            return -screenHeight * 1.35
        } else if isLowered {
            return 0
        } else {
            return -screenHeight * 1.35
        }
    }
    

    
    // MARK: - Sign Assembly
    @ViewBuilder
    private func signAssembly(width: CGFloat, height: CGFloat) -> some View {
        ZStack {
            // Rigging Cables Layered Behind the Sign
            HStack {
                Spacer()
                Rectangle()
                    .fill(
                        LinearGradient(
                            gradient: Gradient(colors: [
                                Color.white.opacity(0.3),
                                Color(hex: "3c2846").opacity(0.85),
                                Color(hex: "ffd778").opacity(0.6)
                            ]),
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .frame(width: 3, height: 1400)
                    .offset(x: -width * 0.255, y: -700 - height * 0.22)
                    .shadow(color: .black.opacity(0.8), radius: 3)
                
                Rectangle()
                    .fill(
                        LinearGradient(
                            gradient: Gradient(colors: [
                                Color.white.opacity(0.3),
                                Color(hex: "3c2846").opacity(0.85),
                                Color(hex: "ffd778").opacity(0.6)
                            ]),
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .frame(width: 3, height: 1400)
                    .offset(x: width * 0.255, y: -700 - height * 0.22)
                    .shadow(color: .black.opacity(0.8), radius: 3)
                Spacer()
            }
            .allowsHitTesting(false)
            .zIndex(1)

            // Sign Frame (Layered in front of cables)
            Image("AnatomyTitleSign")
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(width: width, height: height)
                .zIndex(2)
            
            // Title Graphic
            Image("AnatomyTitle")
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(width: width, height: height)
                .shadow(color: .black.opacity(0.4), radius: 4, y: 2)
                .zIndex(3)
            
            // 36 Bulb Overlays
            ForEach(0..<bulbCoords.count, id: \.self) { idx in
                let coord = bulbCoords[idx]
                let bulbDiameter = width * 0.0215
                let isLit = litBulbs.contains(idx)
                let isFlickering = flickeringBulbs.contains(idx)
                let chaseActive = isMarqueeChasing && ((idx + chasePhase) % 4 == 0)
                
                ZStack {
                    if !isLit && !isFlickering {
                        // Unlit socket cover
                        Circle()
                            .fill(
                                RadialGradient(
                                    gradient: Gradient(colors: [
                                        Color(hex: "735438"),
                                        Color(hex: "3a221b"),
                                        Color(hex: "1c0e0b")
                                    ]),
                                    center: .topLeading,
                                    startRadius: 1,
                                    endRadius: bulbDiameter * 0.6
                                )
                            )
                            .frame(width: bulbDiameter, height: bulbDiameter)
                            .shadow(color: .black.opacity(0.6), radius: 2, y: 1)
                    }
                    
                    if isLit || isFlickering {
                        // Glowing Bloom Halo
                        Circle()
                            .fill(
                                RadialGradient(
                                    gradient: Gradient(colors: [
                                        Color.white,
                                        Color(hex: "ffeb82").opacity(0.85),
                                        Color(hex: "ffaf19").opacity(0.65),
                                        Color.clear
                                    ]),
                                    center: .center,
                                    startRadius: 0,
                                    endRadius: bulbDiameter * (chaseActive ? 1.8 : 1.3)
                                )
                            )
                            .frame(width: bulbDiameter * (chaseActive ? 3.2 : 2.6), height: bulbDiameter * (chaseActive ? 3.2 : 2.6))
                            .scaleEffect(isFlickering ? 1.25 : (chaseActive ? 1.18 : 0.92))
                            .opacity(isFlickering ? 0.95 : (chaseActive ? 1.0 : 0.45))
                            .animation(.easeInOut(duration: 0.15), value: isFlickering)
                            .animation(.easeInOut(duration: 0.22), value: chasePhase)
                        
                        // Bright Core Filament
                        Circle()
                            .fill(
                                RadialGradient(
                                    gradient: Gradient(colors: [
                                        Color.white,
                                        Color(hex: "fffadb"),
                                        Color(hex: "ffd447"),
                                        Color(hex: "ff9d00")
                                    ]),
                                    center: .center,
                                    startRadius: 0,
                                    endRadius: bulbDiameter * 0.5
                                )
                            )
                            .frame(width: bulbDiameter * (chaseActive ? 0.95 : 0.75), height: bulbDiameter * (chaseActive ? 0.95 : 0.75))
                            .scaleEffect(chaseActive ? 1.12 : 0.85)
                            .opacity(chaseActive ? 1.0 : 0.6)
                            .shadow(color: .white, radius: chaseActive ? 5 : 2)
                            .shadow(color: Color(hex: "ffc107"), radius: chaseActive ? 10 : 4)
                            .animation(.easeInOut(duration: 0.22), value: chasePhase)
                    }
                }
                .position(x: coord.x * width, y: coord.y * height)
            }
            .zIndex(4)
        }
        .frame(width: width, height: height)
        .shadow(color: Color.black.opacity(0.65), radius: 25, y: 15)
        .onTapGesture {
            shimmerBulbs()
        }
    }
    
    // MARK: - Animation Sequence
    private func scheduleAfter(_ delay: TimeInterval, _ action: @escaping () -> Void) {
        let work = DispatchWorkItem(block: action)
        pendingWorkItems.append(work)
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: work)
    }

    private func cancelPendingSequence() {
        for item in pendingWorkItems {
            item.cancel()
        }
        pendingWorkItems.removeAll()
    }

    private func skipAnimationSequence() {
        cancelPendingSequence()
        stopChaseTimer()
        HapticManager.shared.lightTap()
        withAnimation(.easeOut(duration: 0.25)) {
            isMarqueeChasing = false
            isRisingUp = true
            vignetteOpacity = 0.0
            curtainBackdropOpacity = 0.0
            curtainClosedOpacity = 0.0
            curtainPartedOpacity = 0.0
            isParting = true
            curtainsCleared = true
            isPromptVisible = true
            areCharactersInteractive = true
        }
    }

    private func startAnimationSequence() {
        cancelPendingSequence()
        stopChaseTimer()
        isLowered = false
        isRisingUp = false
        litBulbs.removeAll()
        flickeringBulbs.removeAll()
        isMarqueeChasing = false
        isParting = false
        curtainsCleared = false
        curtainBackdropOpacity = 1.0
        curtainClosedOpacity = 1.0
        curtainPartedOpacity = 0.0
        vignetteOpacity = 1.0
        isPromptVisible = false
        selectedCharacter = nil
        isConfirmed = false
        areCharactersInteractive = false
        selectedSystemId = nil
        isSystemSelectionSecondary = false
        selectedOrganId = nil
        selectedBoneId = nil
        selectedMuscleId = nil
        
        // 1. Lower sign from rafters
        scheduleAfter(0.1) {
            withAnimation(.spring(response: 1.4, dampingFraction: 0.82)) {
                isLowered = true
            }
        }
        
        // 2. Once centered (~1.4s), start clockwise sequential bulb flicker
        scheduleAfter(1.4) {
            let bulbCount = bulbCoords.count
            let step = 0.038
            
            for i in 0..<bulbCount {
                scheduleAfter(Double(i) * step) {
                    flickeringBulbs.insert(i)
                    if i % 4 == 0 {
                        HapticManager.shared.lightTap()
                    }
                    
                    // Settle to lit after 0.32s
                    scheduleAfter(0.32) {
                        flickeringBulbs.remove(i)
                        litBulbs.insert(i)
                    }
                }
            }
            
            // 3. Once all bulbs go around the sign one time, begin alternating blinking!
            let totalCircuitTime = Double(bulbCount) * step + 0.05
            scheduleAfter(totalCircuitTime) {
                flickeringBulbs.removeAll()
                litBulbs = Set(0..<bulbCount)
                
                withAnimation(.easeInOut(duration: 0.2)) {
                    isMarqueeChasing = true
                }
                startChaseTimer()
                
                // 4. Alternating blinking runs briefly (~1.0s), then sign hoists up & curtains part slowly!
                scheduleAfter(1.0) {
                    stopChaseTimer()
                    isMarqueeChasing = false
                        
                        // Slower sign rise up (2.8s)
                        withAnimation(.easeInOut(duration: 2.8)) {
                            isRisingUp = true
                        }
                        
                        // Vignette fades out to remove dim borders on reveal (1.8s)
                        withAnimation(.easeInOut(duration: 1.8)) {
                            vignetteOpacity = 0.0
                        }
                        
                        // Reveal character selection prompt bar as curtains sweep open (~0.6s)
                        scheduleAfter(0.6) {
                            withAnimation(.easeInOut(duration: 0.75)) {
                                isPromptVisible = true
                                areCharactersInteractive = true
                            }
                        }
                        
                        // Backdrop fades out (0.65s)
                        withAnimation(.easeOut(duration: 0.65)) {
                            curtainBackdropOpacity = 0.0
                        }
                        
                        // Closed curtain crossfades to parted drape (0.85s)
                        withAnimation(.easeInOut(duration: 0.85)) {
                            curtainClosedOpacity = 0.0
                            curtainPartedOpacity = 1.0
                        }
                        
                        // Curtains glide outward slowly (3.2s)
                        withAnimation(.timingCurve(0.22, 1, 0.36, 1, duration: 3.2)) {
                            isParting = true
                        }
                        
                        // 6. Curtains cleared
                        scheduleAfter(3.25) {
                            curtainsCleared = true
                        }
                    }
                }
            }
        }
    
    private func shimmerBulbs() {
        guard isLowered && !isRisingUp else { return }
        HapticManager.shared.lightTap()
        for i in 0..<bulbCoords.count {
            DispatchQueue.main.asyncAfter(deadline: .now() + Double(i % 6) * 0.05) {
                litBulbs.remove(i)
                flickeringBulbs.insert(i)
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                    flickeringBulbs.remove(i)
                    litBulbs.insert(i)
                }
            }
        }
    }
    
    private func startChaseTimer() {
        stopChaseTimer()
        chaseTimer = Timer.scheduledTimer(withTimeInterval: 0.20, repeats: true) { _ in
            chasePhase = (chasePhase + 1) % 4
        }
    }
    
    private func stopChaseTimer() {
        chaseTimer?.invalidate()
        chaseTimer = nil
    }
    
    // MARK: - Accessible Bottom Character Selection Prompt Banner (Spanning Horizontal Screen Length, Semi-transparent)
    @ViewBuilder
    private var bottomPromptBar: some View {
        Button(action: {
            if let muscleId = selectedMuscleId {
                let studio = studioDefinition(for: muscleId)
                withAnimation(.spring(response: 0.38, dampingFraction: 0.8)) {
                    activeStudioOrgan = studio
                }
                HapticManager.shared.lightTap()
            } else if let boneId = selectedBoneId {
                let studio = studioDefinition(for: boneId)
                withAnimation(.spring(response: 0.38, dampingFraction: 0.8)) {
                    activeStudioOrgan = studio
                }
                HapticManager.shared.lightTap()
            } else if let organId = selectedOrganId {
                let studio = studioDefinition(for: organId)
                withAnimation(.spring(response: 0.38, dampingFraction: 0.8)) {
                    activeStudioOrgan = studio
                }
                HapticManager.shared.lightTap()
            } else if let char = selectedCharacter, !isConfirmed {
                handleCharacterTap(char)
            }
        }) {
            HStack(spacing: 9) {
                Circle()
                    .fill(activeStudioOrgan != nil ? Color(hex: "ffd700") : (isConfirmed ? Color(hex: "34d399") : Color(red: 0.98, green: 0.75, blue: 0.14)))
                    .frame(width: (isConfirmed || activeStudioOrgan != nil) ? 10 : 8, height: (isConfirmed || activeStudioOrgan != nil) ? 10 : 8)
                    .shadow(
                        color: activeStudioOrgan != nil ? Color(hex: "ffd700").opacity(0.85) : (isConfirmed ? Color(hex: "34d399").opacity(0.85) : Color(red: 0.98, green: 0.75, blue: 0.14, opacity: 0.7)),
                        radius: 4
                    )
                
                Text(promptText)
                    .font(.system(size: 15.5, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 52)
            .background(
                LinearGradient(
                    colors: activeStudioOrgan != nil ? [
                        Color(hex: "1a0d32").opacity(0.92),
                        Color(hex: "2a1450").opacity(0.98)
                    ] : (isConfirmed ? [
                        Color(hex: "0e2e20").opacity(0.85),
                        Color(hex: "14442e").opacity(0.92)
                    ] : (selectedCharacter != nil ? [
                        Color(hex: "1a0d32").opacity(0.78),
                        Color(hex: "261248").opacity(0.86)
                    ] : [
                        Color(red: 0.06, green: 0.03, blue: 0.13, opacity: 0.65),
                        Color(red: 0.09, green: 0.05, blue: 0.19, opacity: 0.72)
                    ])),
                    startPoint: .top,
                    endPoint: .bottom
                )
                .background(.ultraThinMaterial)
            )
            .overlay(
                Rectangle()
                    .fill(activeStudioOrgan != nil ? Color(hex: "ffd700").opacity(0.75) : (isConfirmed ? Color(hex: "34d399").opacity(0.45) : (selectedCharacter != nil ? Color(hex: "ffd700").opacity(0.35) : Color.white.opacity(0.16))))
                    .frame(height: 1.0),
                alignment: .top
            )
            .shadow(color: Color.black.opacity(0.32), radius: 10, y: -3)
        }
        .buttonStyle(PlainButtonStyle())
        .allowsHitTesting(selectedMuscleId != nil || selectedBoneId != nil || selectedOrganId != nil || (selectedCharacter != nil && !isConfirmed))
    }

    private var promptText: String {
        if let _ = activeStudioOrgan {
            return "Pick a tool and color, then draw with your finger!"
        } else if let muscle = selectedMuscleName {
            return "\(muscle) - Tap again to see and draw!"
        } else if let bone = selectedBoneName {
            return "\(bone) - Tap again to see and draw!"
        } else if let organ = selectedOrganName {
            return "\(organ) - Tap again to see and draw!"
        } else if isConfirmed {
            if selectedSystemId == nil {
                return "Select a skin tone and body system to start!"
            } else {
                return "Use the magnifying glass to explore!"
            }
        } else if selectedCharacter != nil {
            return "Tap again to start!"
        } else {
            return "Pick a character to start!"
        }
    }

    private var selectedOrganName: String? {
        guard let id = selectedOrganId else { return nil }
        return frontalOrgans.first(where: { $0.id == id })?.name
    }

    private var selectedBoneName: String? {
        guard let id = selectedBoneId else { return nil }
        return bones.first(where: { $0.id == id })?.name
    }

    private var selectedMuscleName: String? {
        guard let gid = selectedMuscleId else { return nil }
        return musclePieces(for: selectedCharacter ?? "younger-boy").first(where: { $0.groupId == gid })?.name
    }

    // MARK: - Character Selection & Spotlight Helpers
    @ViewBuilder
    private func characterLayer(_ name: String, charId: String, proxy: GeometryProxy) -> some View {
        let isSelected = selectedCharacter == charId
        
        Image(name)
            .resizable()
            .aspectRatio(contentMode: .fill)
            .frame(width: proxy.size.width, height: proxy.size.height)
            .clipped()
            .opacity(1.0)
            .scaleEffect(isSelected ? (isConfirmed ? 1.04 : 1.02) : 1.0, anchor: .bottom)
            .shadow(
                color: isSelected ? Color(hex: "ffd764").opacity(isConfirmed ? 0.9 : 0.75) : .clear,
                radius: isSelected ? (isConfirmed ? 10 : 6) : 0
            )
            .animation(.spring(response: 0.38, dampingFraction: 0.68), value: selectedCharacter)
            .animation(.spring(response: 0.34, dampingFraction: 0.62), value: isConfirmed)
    }
    
    @ViewBuilder
    private func characterHitboxes(proxy: GeometryProxy) -> some View {
        ZStack {
            Button(action: { handleCharacterTap("older-boy") }) {
                Color.clear
            }
            .frame(width: proxy.size.width * 0.22, height: proxy.size.height * 0.72)
            .position(x: proxy.size.width * 0.1951, y: proxy.size.height * 0.50)
            .contentShape(Rectangle())
            
            Button(action: { handleCharacterTap("younger-boy") }) {
                Color.clear
            }
            .frame(width: proxy.size.width * 0.18, height: proxy.size.height * 0.60)
            .position(x: proxy.size.width * 0.3832, y: proxy.size.height * 0.56)
            .contentShape(Rectangle())
            
            Button(action: { handleCharacterTap("older-girl") }) {
                Color.clear
            }
            .frame(width: proxy.size.width * 0.20, height: proxy.size.height * 0.72)
            .position(x: proxy.size.width * 0.6025, y: proxy.size.height * 0.50)
            .contentShape(Rectangle())
            
            Button(action: { handleCharacterTap("younger-girl") }) {
                Color.clear
            }
            .frame(width: proxy.size.width * 0.24, height: proxy.size.height * 0.68)
            .position(x: proxy.size.width * 0.82, y: proxy.size.height * 0.56)
            .contentShape(Rectangle())
        }
    }
    
    private func handleCharacterTap(_ charId: String) {
        if selectedCharacter == charId && !isConfirmed {
            withAnimation(.spring(response: 0.36, dampingFraction: 0.62)) {
                isConfirmed = true
                hasInteractedWithSkinTone = false
                selectedOrganId = nil
                selectedBoneId = nil
                selectedMuscleId = nil
                activeStudioOrgan = nil
                selectedSystemId = nil
                isSystemSelectionSecondary = false
                magnifierOffset = .zero
                magnifierBaseOffset = .zero
                isMagnifierOverCharacter = false
            }
            HapticManager.shared.successNotification()
        } else {
            withAnimation(.spring(response: 0.42, dampingFraction: 0.82)) {
                selectedCharacter = charId
                isConfirmed = false
                hasInteractedWithSkinTone = false
                selectedOrganId = nil
                selectedBoneId = nil
                selectedMuscleId = nil
                activeStudioOrgan = nil
                selectedSystemId = nil
                isSystemSelectionSecondary = false
                magnifierOffset = .zero
                magnifierBaseOffset = .zero
                isMagnifierOverCharacter = false
            }
            HapticManager.shared.lightTap()
        }
    }
    
    private func characterCenterX(for charId: String, in width: CGFloat) -> CGFloat {
        switch charId {
        case "older-boy": return width * 0.1951
        case "younger-boy": return width * 0.3832
        case "older-girl": return width * 0.6025
        case "younger-girl": return width * 0.8195
        default: return width * 0.5
        }
    }
    
    private func characterDisplayName(for charId: String) -> String {
        switch charId {
        case "older-boy": return "Older Boy"
        case "younger-boy": return "Younger Boy"
        case "older-girl": return "Older Girl"
        case "younger-girl": return "Younger Girl"
        default: return "Character"
        }
    }
    
    // MARK: - Exploration Detail View (Centered Character, Magnifier, System Selection, Skin Tone Picker)
    @ViewBuilder
    private func explorationDetailView(for charId: String, proxy: GeometryProxy) -> some View {
        let magBoxW = proxy.size.width * 0.249
        let magBoxH = proxy.size.height * 0.542
        let magScale = min(magBoxW / 1066.0, magBoxH / 1751.0)
        let magWidth = 1066.0 * magScale
        let magHeight = 1751.0 * magScale
        let dockX = proxy.size.width * 0.185
        let dockY = proxy.size.height * 0.48
        let charHeight = proxy.size.height * 0.903
        let charCenterX = proxy.size.width * 0.50
        let charCenterY = proxy.size.height * 0.495

        ZStack {
            // Selected Stage Background (Matching Screenshot)
            Image("AnatomySelectedBackground")
                .resizable()
                .aspectRatio(contentMode: .fill)
                .frame(width: proxy.size.width, height: proxy.size.height)
                .clipped()
            
            // Centered Solo Confirmed Character Standing on Stage Platform
            ZStack {
                Image(soloCharacterImageName(for: charId))
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                
                if hasInteractedWithSkinTone {
                    Image(soloCharacterImageName(for: charId))
                        .renderingMode(.template)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .foregroundColor(skinToneColor(for: skinToneProgress))
                        .transition(.opacity)
                }
            }
            .frame(height: charHeight)
            .position(x: charCenterX, y: charCenterY)
            .shadow(color: Color.black.opacity(0.35), radius: 16)
            .zIndex(10)

            // Assembled Organs Layer (Revealed through magnifying glass lens when Heart System is active)
            if isSystemSelectionSecondary {
                let organCfg = organLayoutConfig(for: charId)
                let organH = charHeight * organCfg.scale
                let charTopY = charCenterY - (charHeight / 2)
                let organCenterY = charTopY + (charHeight * organCfg.offsetY) + (organH / 2)
                let organCenterX = charCenterX + (proxy.size.width * organCfg.offsetX)
                
                let currentCenterX = dockX + magnifierOffset.width - (magWidth * 0.031)
                let currentCenterY = dockY + magnifierOffset.height - (magHeight * 0.216)
                let lensRadius = magWidth * 0.376
                
                let organBoxW = organH * (477.0 / 1583.0)
                let organList = frontalOrgans
                
                ZStack {
                    ForEach(organList) { organ in
                        let isSel = (selectedOrganId == organ.id)
                        let f = adjustedOrganFactors(for: organ, charId: charId)
                        let w = organBoxW * f.width
                        let h = organH * f.height
                        let ox = -organBoxW / 2 + (organBoxW * f.left) + w / 2
                        let oy = -organH / 2 + (organH * f.top) + h / 2
                        
                        Image(organ.imageName)
                            .resizable()
                            .frame(width: w, height: h)
                            .scaleEffect(isSel ? 1.07 : 1.0)
                            .shadow(color: isSel ? Color(hex: "ffd700") : Color.clear, radius: isSel ? 10 : 0)
                            .shadow(color: isSel ? Color(hex: "ffea00").opacity(0.85) : Color.clear, radius: isSel ? 18 : 0)
                            .offset(x: ox, y: oy)
                            .zIndex(isSel ? 35 : organ.zIndex)
                            .animation(.spring(response: 0.35, dampingFraction: 0.68), value: isSel)
                            .onTapGesture {
                                handleOrganTap(organ.id, organName: organ.name)
                            }
                    }
                }
                .frame(width: organBoxW, height: organH)
                .position(x: organCenterX, y: organCenterY)
                .frame(width: proxy.size.width, height: proxy.size.height)
                .mask(
                    Circle()
                        .frame(width: lensRadius * 2, height: lensRadius * 2)
                        .position(x: currentCenterX, y: currentCenterY)
                )
                .opacity(isMagnifierOverCharacter ? 1.0 : 0.0)
                .animation(.easeInOut(duration: 0.15), value: isMagnifierOverCharacter)
                .zIndex(15)
                .allowsHitTesting(isMagnifierOverCharacter)
            }

            // Assembled Skeleton Layer (Revealed through magnifying glass lens when Skeletal System is active)
            if selectedSystemId == "skeletal" {
                let currentCenterX = dockX + magnifierOffset.width - (magWidth * 0.031)
                let currentCenterY = dockY + magnifierOffset.height - (magHeight * 0.216)
                let lensRadius = magWidth * 0.376
                
                let charAspect = characterAspect(for: charId)
                let charW = charHeight * charAspect
                let pieces = skeletonPieces(for: charId)
                
                ZStack {
                    ForEach(pieces) { piece in
                        let isSel = (selectedBoneId == piece.parentBoneId)
                        let hasSel = (selectedBoneId != nil)
                        let pw = charW * (piece.width / 100.0)
                        let ph = charHeight * (piece.height / 100.0)
                        let ox = -charW / 2.0 + (charW * (piece.x / 100.0))
                        let oy = -charHeight / 2.0 + (charHeight * (piece.y / 100.0))
                        
                        Image(piece.imageName)
                            .resizable()
                            .frame(width: pw, height: ph)
                            .rotationEffect(.degrees(piece.rotationAngle))
                            .opacity((hasSel && !isSel) ? 0.25 : 1.0)
                            .grayscale((hasSel && !isSel) ? 0.8 : 0.0)
                            .scaleEffect(isSel ? 1.06 : 1.0)
                            .shadow(color: isSel ? Color(hex: "ffd700") : Color.clear, radius: isSel ? 10 : 0)
                            .shadow(color: isSel ? Color(hex: "ffea00").opacity(0.85) : Color.clear, radius: isSel ? 18 : 0)
                            .offset(x: ox, y: oy)
                            .zIndex(isSel ? 35 : piece.zIndex)
                            .animation(.spring(response: 0.35, dampingFraction: 0.68), value: isSel)
                            .onTapGesture {
                                handleBoneTap(piece.parentBoneId, boneName: piece.name)
                            }
                    }
                }
                .frame(width: charW, height: charHeight)
                .position(x: charCenterX, y: charCenterY)
                .frame(width: proxy.size.width, height: proxy.size.height)
                .mask(
                    Circle()
                        .frame(width: lensRadius * 2, height: lensRadius * 2)
                        .position(x: currentCenterX, y: currentCenterY)
                )
                .opacity(isMagnifierOverCharacter ? 1.0 : 0.0)
                .animation(.easeInOut(duration: 0.15), value: isMagnifierOverCharacter)
                .zIndex(15)
                .allowsHitTesting(isMagnifierOverCharacter)
            }

            // Assembled Interactive Functional Muscle Groups Layer (Revealed through magnifying glass lens when active)
            if selectedSystemId == "muscular" {
                let currentCenterX = dockX + magnifierOffset.width - (magWidth * 0.031)
                let currentCenterY = dockY + magnifierOffset.height - (magHeight * 0.216)
                let lensRadius = magWidth * 0.376
                let charAspect = characterAspect(for: charId)
                let charW = charHeight * charAspect
                let groups = musclePieces(for: charId)

                ZStack {
                    ForEach(groups) { group in
                        let isSel = (selectedMuscleId == group.groupId)
                        let gw = charW * group.width
                        let gh = charHeight * group.height
                        let ox = -charW / 2.0 + (charW * group.left) + gw / 2.0
                        let oy = -charHeight / 2.0 + (charHeight * group.top) + gh / 2.0

                        Image(group.imageName)
                            .resizable()
                            .frame(width: gw, height: gh)
                            .scaleEffect(isSel ? 1.05 : 1.0)
                            .shadow(color: isSel ? Color(hex: "ffd700") : Color.clear, radius: isSel ? 10 : 0)
                            .shadow(color: isSel ? Color(hex: "ffea00").opacity(0.85) : Color.clear, radius: isSel ? 18 : 0)
                            .offset(x: ox, y: oy)
                            .zIndex(isSel ? 35 : group.zIndex)
                            .animation(.spring(response: 0.35, dampingFraction: 0.68), value: isSel)
                            .onTapGesture {
                                handleMuscleTap(group.groupId, muscleName: group.name)
                            }
                    }
                }
                .frame(width: charW, height: charHeight)
                .position(x: charCenterX, y: charCenterY)
                .frame(width: proxy.size.width, height: proxy.size.height)
                .mask(
                    Circle()
                        .frame(width: lensRadius * 2, height: lensRadius * 2)
                        .position(x: currentCenterX, y: currentCenterY)
                )
                .opacity(isMagnifierOverCharacter ? 1.0 : 0.0)
                .animation(.easeInOut(duration: 0.15), value: isMagnifierOverCharacter)
                .zIndex(15)
                .allowsHitTesting(isMagnifierOverCharacter)
            }

            // Assembled Nervous Layer (Revealed through magnifying glass lens when active)
            if selectedSystemId == "nervous" {
                let charSuffix: String = {
                    switch charId {
                    case "younger-girl": return "YoungerGirl"
                    case "older-boy": return "OlderBoy"
                    case "older-girl": return "OlderGirl"
                    default: return "YoungerBoy"
                    }
                }()
                let currentCenterX = dockX + magnifierOffset.width - (magWidth * 0.031)
                let currentCenterY = dockY + magnifierOffset.height - (magHeight * 0.216)
                let lensRadius = magWidth * 0.376
                let charAspect = characterAspect(for: charId)
                let charW = charHeight * charAspect

                Image("AnatomyNervous\(charSuffix)")
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: charW, height: charHeight)
                    .position(x: charCenterX, y: charCenterY)
                    .frame(width: proxy.size.width, height: proxy.size.height)
                    .mask(
                        Circle()
                            .frame(width: lensRadius * 2, height: lensRadius * 2)
                            .position(x: currentCenterX, y: currentCenterY)
                    )
                    .opacity(isMagnifierOverCharacter ? 1.0 : 0.0)
                    .animation(.easeInOut(duration: 0.15), value: isMagnifierOverCharacter)
                    .zIndex(15)
                    .allowsHitTesting(false)
            }
            
            // Left: Magnifying Glass Dock (Permanently Displays Magnifying Glass 2 left behind)
            Image("AnatomyMagnifyingGlass2")
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(width: magWidth, height: magHeight)
                .shadow(color: Color(hex: "50a0ff").opacity(0.85), radius: 14)
                .position(x: dockX, y: dockY)
                .onTapGesture {
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.72)) {
                        magnifierOffset = .zero
                        magnifierBaseOffset = .zero
                        magnifierTiltAngle = .zero
                        magnifierDragAnchor = .center
                        isMagnifierOverCharacter = false
                    }
                    HapticManager.shared.lightTap()
                }
            
            // Left: Interactive Draggable Magnifying Glass Tool (80% transparent lens over central character)
            ZStack {
                Image("AnatomyMagnifyingGlass1")
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .opacity(isMagnifierOverCharacter ? 0 : 1)
                
                Image("AnatomyMagnifyingGlass1Transparent")
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .opacity(isMagnifierOverCharacter ? 1 : 0)
            }
            .frame(width: magWidth, height: magHeight)
            .rotationEffect(magnifierTiltAngle, anchor: magnifierDragAnchor)
            .shadow(color: Color.black.opacity(isDraggingMagnifier ? 0.45 : 0.28), radius: isDraggingMagnifier ? 18 : 10, y: isDraggingMagnifier ? 10 : 5)
            .position(x: dockX, y: dockY)
            .offset(magnifierOffset)
            .gesture(
                DragGesture(minimumDistance: 0, coordinateSpace: .named("anatomyExplorationSpace"))
                    .onChanged { value in
                        if !isDraggingMagnifier {
                            isDraggingMagnifier = true
                            lastDragLocationX = value.location.x
                            let anchorX = max(0.05, min(0.95, value.startLocation.x / magWidth))
                            let anchorY = max(0.05, min(0.95, value.startLocation.y / magHeight))
                            magnifierDragAnchor = UnitPoint(x: anchorX, y: anchorY)
                            HapticManager.shared.selectionChanged()
                        }
                        
                        let deltaX = value.location.x - lastDragLocationX
                        lastDragLocationX = value.location.x
                        let targetDeg = max(-7.5, min(7.5, Double(deltaX) * 0.85))
                        withAnimation(.interactiveSpring(response: 0.2, dampingFraction: 0.7)) {
                            magnifierTiltAngle = .degrees(targetDeg)
                        }
                        
                        magnifierOffset = CGSize(
                            width: magnifierBaseOffset.width + value.translation.width,
                            height: magnifierBaseOffset.height + value.translation.height
                        )
                        
                        let currentCenterX = dockX + magnifierOffset.width - (magWidth * 0.031)
                        let currentCenterY = dockY + magnifierOffset.height - (magHeight * 0.216)
                        
                        let charMinX = proxy.size.width * 0.32
                        let charMaxX = proxy.size.width * 0.68
                        let charMinY = proxy.size.height * 0.03
                        let charMaxY = proxy.size.height * 0.92
                        
                        let over = (currentCenterX >= charMinX && currentCenterX <= charMaxX &&
                                    currentCenterY >= charMinY && currentCenterY <= charMaxY)
                        
                        if over != isMagnifierOverCharacter {
                            isMagnifierOverCharacter = over
                            HapticManager.shared.lightTap()
                        }
                    }
                    .onEnded { value in
                        isDraggingMagnifier = false
                        magnifierBaseOffset = magnifierOffset
                        
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.65)) {
                            magnifierTiltAngle = .zero
                        }
                        
                        let dist = hypot(magnifierOffset.width, magnifierOffset.height)
                        let dragDist = hypot(value.translation.width, value.translation.height)
                        if dragDist < 9 {
                            // Tap on lens over character using exact tap location
                            if isMagnifierOverCharacter {
                                if isSystemSelectionSecondary {
                                    hitTestOrganAtPoint(value.location, charId: charId, proxy: proxy)
                                } else if selectedSystemId == "skeletal" {
                                    hitTestBoneAtPoint(value.location, charId: charId, proxy: proxy)
                                } else if selectedSystemId == "muscular" {
                                    hitTestMuscleAtPoint(value.location, charId: charId, proxy: proxy)
                                }
                            }
                        } else if dist < 60 {
                            withAnimation(.spring(response: 0.4, dampingFraction: 0.72)) {
                                magnifierOffset = .zero
                                magnifierBaseOffset = .zero
                                magnifierTiltAngle = .zero
                                magnifierDragAnchor = .center
                                isMagnifierOverCharacter = false
                                selectedOrganId = nil
                                selectedBoneId = nil
                                selectedMuscleId = nil
                            }
                        }
                        HapticManager.shared.lightTap()
                    }
            )
            .animation(.easeInOut(duration: 0.2), value: isMagnifierOverCharacter)
            .zIndex(20)
            
            // Right Top: System Selection Card
            systemSelectionCard(proxy: proxy)
            
            // Right Bottom: Interactive Skin Tone Slider Card
            skinToneSliderCard(proxy: proxy)
                .zIndex(30)

            // Bottom Organ Tap Prompt Banner (Persists even after tap to voice)
            if let selectedId = selectedOrganId,
               let organ = frontalOrgans.first(where: { $0.id == selectedId }) {
                Button(action: {
                    let studio = studioDefinition(for: organ.id)
                    withAnimation(.spring(response: 0.38, dampingFraction: 0.8)) {
                        activeStudioOrgan = studio
                    }
                    HapticManager.shared.lightTap()
                }) {
                    HStack(spacing: 12) {
                        Circle()
                            .fill(Color(hex: "ffd700"))
                            .frame(width: 10, height: 10)
                            .shadow(color: Color(hex: "ffd700"), radius: 6)
                        
                        Text("\(organ.name) - Tap again to see and draw!")
                            .font(.system(size: 15, weight: .semibold, design: .rounded))
                            .foregroundColor(.white)
                        
                        Image(systemName: "paintpalette.fill")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(Color(hex: "ffd700"))
                    }
                    .padding(.horizontal, 24)
                    .padding(.vertical, 12)
                    .background(
                        Capsule()
                            .fill(
                                LinearGradient(
                                    colors: [Color(hex: "1a0e34").opacity(0.92), Color(hex: "2a1450").opacity(0.98)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            .overlay(
                                Capsule()
                                    .stroke(Color(hex: "ffd700").opacity(0.75), lineWidth: 1.5)
                            )
                            .shadow(color: Color(hex: "ffd700").opacity(0.35), radius: 16)
                    )
                }
                .buttonStyle(PlainButtonStyle())
                .position(x: proxy.size.width * 0.50, y: proxy.size.height * 0.94)
                .transition(.move(edge: .bottom).combined(with: .opacity))
                .zIndex(40)
            }

            // Bottom Bone Tap Prompt Banner (Persists even after tap to voice)
            if let selectedBId = selectedBoneId,
               let bone = bones.first(where: { $0.id == selectedBId }) {
                Button(action: {
                    let studio = studioDefinition(for: bone.id)
                    withAnimation(.spring(response: 0.38, dampingFraction: 0.8)) {
                        activeStudioOrgan = studio
                    }
                    HapticManager.shared.lightTap()
                }) {
                    HStack(spacing: 12) {
                        Circle()
                            .fill(Color(hex: "ffd700"))
                            .frame(width: 10, height: 10)
                            .shadow(color: Color(hex: "ffd700"), radius: 6)
                        
                        Text("\(bone.name) - Tap again to see and draw!")
                            .font(.system(size: 15, weight: .semibold, design: .rounded))
                            .foregroundColor(.white)
                        
                        Image(systemName: "paintpalette.fill")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(Color(hex: "ffd700"))
                    }
                    .padding(.horizontal, 24)
                    .padding(.vertical, 12)
                    .background(
                        Capsule()
                            .fill(
                                LinearGradient(
                                    colors: [Color(hex: "1a0e34").opacity(0.92), Color(hex: "2a1450").opacity(0.98)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            .overlay(
                                Capsule()
                                    .stroke(Color(hex: "ffd700").opacity(0.75), lineWidth: 1.5)
                            )
                            .shadow(color: Color(hex: "ffd700").opacity(0.35), radius: 16)
                    )
                }
                .buttonStyle(PlainButtonStyle())
                .position(x: proxy.size.width * 0.50, y: proxy.size.height * 0.94)
                .transition(.move(edge: .bottom).combined(with: .opacity))
                .zIndex(40)
            }

            // Bottom Muscle Group Tap Prompt Banner
            if let selectedMId = selectedMuscleId,
               let muscle = musclePieces(for: charId).first(where: { $0.groupId == selectedMId }) {
                Button(action: {
                    let studio = studioDefinition(for: muscle.groupId)
                    withAnimation(.spring(response: 0.38, dampingFraction: 0.8)) {
                        activeStudioOrgan = studio
                    }
                    HapticManager.shared.lightTap()
                }) {
                    HStack(spacing: 12) {
                        Circle()
                            .fill(Color(hex: "ffd700"))
                            .frame(width: 10, height: 10)
                            .shadow(color: Color(hex: "ffd700"), radius: 6)

                        Text("\(muscle.name) - Tap again to see and draw!")
                            .font(.system(size: 15, weight: .semibold, design: .rounded))
                            .foregroundColor(.white)

                        Image(systemName: "paintpalette.fill")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(Color(hex: "ffd700"))
                    }
                    .padding(.horizontal, 24)
                    .padding(.vertical, 12)
                    .background(
                        Capsule()
                            .fill(
                                LinearGradient(
                                    colors: [Color(hex: "1a0e34").opacity(0.92), Color(hex: "2a1450").opacity(0.98)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            .overlay(
                                Capsule()
                                    .stroke(Color(hex: "ffd700").opacity(0.75), lineWidth: 1.5)
                            )
                            .shadow(color: Color(hex: "ffd700").opacity(0.35), radius: 16)
                    )
                }
                .buttonStyle(PlainButtonStyle())
                .position(x: proxy.size.width * 0.50, y: proxy.size.height * 0.94)
                .transition(.move(edge: .bottom).combined(with: .opacity))
                .zIndex(40)
            }
        }
        .coordinateSpace(name: "anatomyExplorationSpace")
    }
    
    private func handleOrganTap(_ organId: String, organName: String) {
        if selectedOrganId == organId {
            let studio = studioDefinition(for: organId)
            withAnimation(.spring(response: 0.38, dampingFraction: 0.8)) {
                activeStudioOrgan = studio
            }
            HapticManager.shared.lightTap()
        } else {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.72)) {
                selectedOrganId = organId
            }
            speakOrgan(organName)
            HapticManager.shared.lightTap()
        }
    }
    
    private func speakOrgan(_ name: String) {
        // Keep prior text prompt up even after tap to voice
        HapticManager.shared.lightTap()
        let utterance = AVSpeechUtterance(string: name)
        utterance.rate = 0.48
        utterance.pitchMultiplier = 1.08
        speechSynthesizer.stopSpeaking(at: .immediate)
        speechSynthesizer.speak(utterance)
    }

    private static let organCharOverrides: [String: [String: (left: CGFloat, top: CGFloat, width: CGFloat, height: CGFloat)]] = [
        "younger-boy": [
            "brain": (0.1393, -0.0233, 0.7255, 0.2116)
        ],
        "younger-girl": [
            "brain":      (0.1600, -0.0120, 0.6800, 0.2040),
            "thyroid":    (0.3690,  0.2280, 0.2700, 0.0880),
            "lungs":      (0.0250,  0.2950, 0.9500, 0.3050),
            "heart":      (0.4550,  0.4050, 0.3600, 0.1480),
            "liver":      (0.1100,  0.5350, 0.7800, 0.1600),
            "stomach":    (0.3700,  0.6020, 0.5100, 0.1450),
            "kidneys":    (0.1400,  0.6720, 0.7100, 0.1220),
            "intestines": (0.0400,  0.6550, 0.9000, 0.2850),
            "bladder":    (0.2850,  0.8450, 0.4300, 0.1500)
        ],
        "older-boy": [
            "brain":      (0.2200, -0.0030, 0.5600, 0.2080),
            "thyroid":    (0.3600,  0.2450, 0.2800, 0.0860),
            "lungs":      (0.0200,  0.3180, 0.9600, 0.2900),
            "heart":      (0.4600,  0.4220, 0.3450, 0.1350),
            "liver":      (0.0900,  0.5400, 0.8200, 0.1650),
            "stomach":    (0.3850,  0.6300, 0.4900, 0.1380),
            "kidneys":    (0.1350,  0.7000, 0.7200, 0.1180),
            "intestines": (0.0500,  0.7100, 0.8900, 0.2380),
            "bladder":    (0.2850,  0.8220, 0.4300, 0.1420)
        ],
        "older-girl": [
            "brain":      (0.2050, -0.0030, 0.5900, 0.2120),
            "thyroid":    (0.3600,  0.2480, 0.2800, 0.0860),
            "lungs":      (0.0250,  0.3200, 0.9500, 0.2880),
            "heart":      (0.4600,  0.4240, 0.3400, 0.1340),
            "liver":      (0.0950,  0.5420, 0.8100, 0.1650),
            "stomach":    (0.3850,  0.6320, 0.4850, 0.1360),
            "kidneys":    (0.1400,  0.7020, 0.7100, 0.1160),
            "intestines": (0.0550,  0.7120, 0.8800, 0.2360),
            "bladder":    (0.2900,  0.8250, 0.4200, 0.1400)
        ]
    ]

    private func adjustedOrganFactors(for organ: AnatomicalOrganItem, charId: String) -> (left: CGFloat, top: CGFloat, width: CGFloat, height: CGFloat) {
        if let ov = Self.organCharOverrides[charId]?[organ.id] {
            return ov
        }
        return (organ.left, organ.top, organ.width, organ.height)
    }

    private func organRect(for organ: AnatomicalOrganItem, charId: String, organBoxX0: CGFloat, organBoxY0: CGFloat, organBoxW: CGFloat, organH: CGFloat) -> CGRect {
        let f = adjustedOrganFactors(for: organ, charId: charId)
        return CGRect(
            x: organBoxX0 + (organBoxW * f.left),
            y: organBoxY0 + (organH * f.top),
            width: organBoxW * f.width,
            height: organH * f.height
        )
    }

    private func hitTestOrganAtPoint(_ point: CGPoint, charId: String, proxy: GeometryProxy) {
        let organCfg = organLayoutConfig(for: charId)
        let charHeight = proxy.size.height * 0.903
        let organH = charHeight * organCfg.scale
        let charTopY = (proxy.size.height * 0.495) - (charHeight / 2)
        let organBoxY0 = charTopY + (charHeight * organCfg.offsetY)
        let organBoxW = organH * (477.0 / 1583.0)
        let organBoxX0 = (proxy.size.width * 0.50) + (proxy.size.width * organCfg.offsetX) - (organBoxW / 2)

        let sortedOrgans = frontalOrgans.sorted { $0.zIndex > $1.zIndex }

        // Pass 1: exact visible non-transparent pixel under tap
        for organ in sortedOrgans {
            let rect = organRect(for: organ, charId: charId, organBoxX0: organBoxX0, organBoxY0: organBoxY0, organBoxW: organBoxW, organH: organH)
            if rect.width > 0 && rect.height > 0 {
                let u = (point.x - rect.minX) / rect.width
                let v = (point.y - rect.minY) / rect.height
                if u >= 0 && u <= 1 && v >= 0 && v <= 1 &&
                    AnatomyAlphaHitCache.shared.sampleAlpha(imageName: organ.imageName, u: u, v: v) > 25 {
                    handleOrganTap(organ.id, organName: organ.name)
                    return
                }
            }
        }

        // Pass 2: forgiving 22pt touch radius finding nearest visible opaque organ
        let radii: [CGFloat] = [6, 12, 18, 22]
        let angles = 12
        for r in radii {
            for a in 0..<angles {
                let theta = (CGFloat(a) / CGFloat(angles)) * .pi * 2
                let sx = point.x + cos(theta) * r
                let sy = point.y + sin(theta) * r
                for organ in sortedOrgans {
                    let rect = organRect(for: organ, charId: charId, organBoxX0: organBoxX0, organBoxY0: organBoxY0, organBoxW: organBoxW, organH: organH)
                    if rect.width > 0 && rect.height > 0 {
                        let u = (sx - rect.minX) / rect.width
                        let v = (sy - rect.minY) / rect.height
                        if u >= 0 && u <= 1 && v >= 0 && v <= 1 &&
                            AnatomyAlphaHitCache.shared.sampleAlpha(imageName: organ.imageName, u: u, v: v) > 25 {
                            handleOrganTap(organ.id, organName: organ.name)
                            return
                        }
                    }
                }
            }
        }
    }

    private func characterAspect(for charId: String) -> CGFloat {
        switch charId {
        case "older-boy": return 200.0 / 681.0
        case "younger-boy": return 186.0 / 538.0
        case "older-girl": return 209.0 / 681.0
        case "younger-girl": return 199.0 / 544.0
        default: return 186.0 / 538.0
        }
    }

    private func skeletonPieces(for charId: String) -> [AnatomicalBonePiece] {
        switch charId {
        case "younger-boy":
            return [
                AnatomicalBonePiece(id: "skull", parentBoneId: "skull", name: "Skull", x: 49.8, y: 13.8, width: 44.8, height: 19.5, rotationAngle: 0.0, zIndex: 10, imageName: "AnatomyBoneYoungerBoySkull"),
                AnatomicalBonePiece(id: "spine", parentBoneId: "spine", name: "Spine", x: 49.8, y: 39.2, width: 10.7, height: 33.2, rotationAngle: 0.0, zIndex: 1, imageName: "AnatomyBoneYoungerBoySpine"),
                AnatomicalBonePiece(id: "ribcage", parentBoneId: "ribcage", name: "Ribcage", x: 49.8, y: 37.3, width: 71.0, height: 21.7, rotationAngle: 0.0, zIndex: 3, imageName: "AnatomyBoneYoungerBoyRibcage"),
                AnatomicalBonePiece(id: "pelvis", parentBoneId: "pelvis", name: "Pelvis", x: 49.8, y: 57.6, width: 57.8, height: 15.4, rotationAngle: 0.0, zIndex: 2, imageName: "AnatomyBoneYoungerBoyPelvis"),
                AnatomicalBonePiece(id: "humerus_l", parentBoneId: "humerus", name: "Humerus", x: 13.6, y: 38.3, width: 19.9, height: 16.0, rotationAngle: 0.0, zIndex: 4, imageName: "AnatomyBoneYoungerBoyHumerusLeft"),
                AnatomicalBonePiece(id: "radius_ulna_l", parentBoneId: "radius_ulna", name: "Radius and Ulna", x: 8.0, y: 52.1, width: 15.5, height: 13.2, rotationAngle: 0.0, zIndex: 5, imageName: "AnatomyBoneYoungerBoyRadiusUlnaLeft"),
                AnatomicalBonePiece(id: "hands_l", parentBoneId: "hands", name: "Hands", x: 7.5, y: 60.8, width: 14.4, height: 5.2, rotationAngle: 0.0, zIndex: 6, imageName: "AnatomyBoneYoungerBoyHandsLeft"),
                AnatomicalBonePiece(id: "humerus_r", parentBoneId: "humerus", name: "Humerus", x: 85.9, y: 38.3, width: 19.5, height: 16.0, rotationAngle: 0.0, zIndex: 4, imageName: "AnatomyBoneYoungerBoyHumerusRight"),
                AnatomicalBonePiece(id: "radius_ulna_r", parentBoneId: "radius_ulna", name: "Radius and Ulna", x: 91.2, y: 52.1, width: 15.5, height: 13.2, rotationAngle: 0.0, zIndex: 5, imageName: "AnatomyBoneYoungerBoyRadiusUlnaRight"),
                AnatomicalBonePiece(id: "hands_r", parentBoneId: "hands", name: "Hands", x: 92.1, y: 61.0, width: 14.4, height: 5.5, rotationAngle: 0.0, zIndex: 6, imageName: "AnatomyBoneYoungerBoyHandsRight"),
                AnatomicalBonePiece(id: "femur_l", parentBoneId: "femur", name: "Femur", x: 33.8, y: 71.3, width: 25.8, height: 19.8, rotationAngle: 0.0, zIndex: 2, imageName: "AnatomyBoneYoungerBoyFemurLeft"),
                AnatomicalBonePiece(id: "fibula_tibia_l", parentBoneId: "fibula_tibia", name: "Tibia and Fibula", x: 29.0, y: 89.4, width: 14.7, height: 17.9, rotationAngle: 0.0, zIndex: 7, imageName: "AnatomyBoneYoungerBoyFibulaTibiaLeft"),
                AnatomicalBonePiece(id: "feet_l", parentBoneId: "feet", name: "Feet", x: 24.1, y: 98.5, width: 21.7, height: 2.9, rotationAngle: 0.0, zIndex: 8, imageName: "AnatomyBoneYoungerBoyFeetLeft"),
                AnatomicalBonePiece(id: "femur_r", parentBoneId: "femur", name: "Femur", x: 65.6, y: 71.3, width: 24.7, height: 19.8, rotationAngle: 0.0, zIndex: 2, imageName: "AnatomyBoneYoungerBoyFemurRight"),
                AnatomicalBonePiece(id: "fibula_tibia_r", parentBoneId: "fibula_tibia", name: "Tibia and Fibula", x: 71.5, y: 89.4, width: 12.9, height: 17.9, rotationAngle: 0.0, zIndex: 7, imageName: "AnatomyBoneYoungerBoyFibulaTibiaRight"),
                AnatomicalBonePiece(id: "feet_r", parentBoneId: "feet", name: "Feet", x: 77.2, y: 98.3, width: 22.1, height: 2.7, rotationAngle: 0.0, zIndex: 8, imageName: "AnatomyBoneYoungerBoyFeetRight")
            ]
                                        case "younger-girl":
            return [
                AnatomicalBonePiece(id: "skull", parentBoneId: "skull", name: "Skull", x: 50.0, y: 12.6, width: 36.27, height: 16.8, rotationAngle: 0.0, zIndex: 10, imageName: "AnatomyBoneSkull"),
                AnatomicalBonePiece(id: "spine", parentBoneId: "spine", name: "Spine", x: 50.0, y: 34.8, width: 12.72, height: 34.0, rotationAngle: 0.0, zIndex: 1, imageName: "AnatomyBoneSpineFull"),
                AnatomicalBonePiece(id: "ribcage", parentBoneId: "ribcage", name: "Ribcage", x: 50.0, y: 32.5, width: 60.56, height: 18.0, rotationAngle: 0.0, zIndex: 3, imageName: "AnatomyBoneRibcageFrontal"),
                AnatomicalBonePiece(id: "pelvis", parentBoneId: "pelvis", name: "Pelvis", x: 50.0, y: 53.6, width: 44.89, height: 11.8, rotationAngle: 0.0, zIndex: 2, imageName: "AnatomyBonePelvis"),
                AnatomicalBonePiece(id: "humerus_l", parentBoneId: "humerus", name: "Humerus", x: 17.9, y: 33.7, width: 15.93, height: 15.2, rotationAngle: 3.1, zIndex: 4, imageName: "AnatomyBoneHumerusLeft"),
                AnatomicalBonePiece(id: "radius_ulna_l", parentBoneId: "radius_ulna", name: "Radius and Ulna", x: 10.5, y: 46.4, width: 16.61, height: 13.2, rotationAngle: 3.8, zIndex: 5, imageName: "AnatomyBoneRadiusUlnaLeft"),
                AnatomicalBonePiece(id: "hands_l", parentBoneId: "hands", name: "Hands", x: 6.3, y: 56.1, width: 8.98, height: 7.6, rotationAngle: -2.0, zIndex: 6, imageName: "AnatomyBoneHandsFrontalLeft"),
                AnatomicalBonePiece(id: "humerus_r", parentBoneId: "humerus", name: "Humerus", x: 82.1, y: 33.7, width: 15.57, height: 15.2, rotationAngle: -3.1, zIndex: 4, imageName: "AnatomyBoneHumerusRight"),
                AnatomicalBonePiece(id: "radius_ulna_r", parentBoneId: "radius_ulna", name: "Radius and Ulna", x: 89.5, y: 46.4, width: 16.67, height: 13.2, rotationAngle: -3.8, zIndex: 5, imageName: "AnatomyBoneRadiusUlnaRight"),
                AnatomicalBonePiece(id: "hands_r", parentBoneId: "hands", name: "Hands", x: 93.7, y: 56.1, width: 8.98, height: 7.6, rotationAngle: 2.0, zIndex: 6, imageName: "AnatomyBoneHandsFrontalRight"),
                AnatomicalBonePiece(id: "femur_l", parentBoneId: "femur", name: "Femur", x: 39.4, y: 65.4, width: 16.45, height: 19.6, rotationAngle: 8.1, zIndex: 1, imageName: "AnatomyBoneFemurLeft"),
                AnatomicalBonePiece(id: "fibula_tibia_l", parentBoneId: "fibula_tibia", name: "Tibia and Fibula", x: 38.1, y: 83.2, width: 14.9, height: 20.0, rotationAngle: -0.1, zIndex: 7, imageName: "AnatomyBoneFibulaTibiaLeft"),
                AnatomicalBonePiece(id: "feet_l", parentBoneId: "feet", name: "Feet", x: 35.0, y: 95.0, width: 14.37, height: 5.6, rotationAngle: 1.0, zIndex: 8, imageName: "AnatomyBoneFeetFrontalLeft"),
                AnatomicalBonePiece(id: "femur_r", parentBoneId: "femur", name: "Femur", x: 60.6, y: 65.4, width: 16.45, height: 19.6, rotationAngle: -8.1, zIndex: 1, imageName: "AnatomyBoneFemurRight"),
                AnatomicalBonePiece(id: "fibula_tibia_r", parentBoneId: "fibula_tibia", name: "Tibia and Fibula", x: 61.9, y: 83.2, width: 14.99, height: 20.0, rotationAngle: 0.1, zIndex: 7, imageName: "AnatomyBoneFibulaTibiaRight"),
                AnatomicalBonePiece(id: "feet_r", parentBoneId: "feet", name: "Feet", x: 65.0, y: 95.0, width: 14.37, height: 5.6, rotationAngle: -1.0, zIndex: 8, imageName: "AnatomyBoneFeetFrontalRight")
            ]
        case "older-boy":
            return [
                AnatomicalBonePiece(id: "skull", parentBoneId: "skull", name: "Skull", x: 50.0, y: 9.2, width: 36.09, height: 13.7, rotationAngle: 0.0, zIndex: 10, imageName: "AnatomyBoneSkull"),
                AnatomicalBonePiece(id: "spine", parentBoneId: "spine", name: "Spine", x: 50.0, y: 31.5, width: 15.03, height: 34.5, rotationAngle: 0.0, zIndex: 1, imageName: "AnatomyBoneSpineFull"),
                AnatomicalBonePiece(id: "ribcage", parentBoneId: "ribcage", name: "Ribcage", x: 50.0, y: 29.8, width: 70.79, height: 17.8, rotationAngle: 0.0, zIndex: 3, imageName: "AnatomyBoneRibcageFrontal"),
                AnatomicalBonePiece(id: "pelvis", parentBoneId: "pelvis", name: "Pelvis", x: 50.0, y: 49.6, width: 51.82, height: 11.4, rotationAngle: 0.0, zIndex: 2, imageName: "AnatomyBonePelvis"),
                AnatomicalBonePiece(id: "humerus_l", parentBoneId: "humerus", name: "Humerus", x: 15.9, y: 31.8, width: 19.09, height: 16.5, rotationAngle: 3.7, zIndex: 4, imageName: "AnatomyBoneHumerusLeft"),
                AnatomicalBonePiece(id: "radius_ulna_l", parentBoneId: "radius_ulna", name: "Radius and Ulna", x: 9.1, y: 45.1, width: 18.09, height: 13.1, rotationAngle: -1.7, zIndex: 5, imageName: "AnatomyBoneRadiusUlnaLeft"),
                AnatomicalBonePiece(id: "hands_l", parentBoneId: "hands", name: "Hands", x: 7.7, y: 54.6, width: 10.07, height: 7.5, rotationAngle: -2.0, zIndex: 6, imageName: "AnatomyBoneHandsFrontalLeft"),
                AnatomicalBonePiece(id: "humerus_r", parentBoneId: "humerus", name: "Humerus", x: 84.1, y: 31.8, width: 18.66, height: 16.5, rotationAngle: -3.7, zIndex: 4, imageName: "AnatomyBoneHumerusRight"),
                AnatomicalBonePiece(id: "radius_ulna_r", parentBoneId: "radius_ulna", name: "Radius and Ulna", x: 90.9, y: 45.1, width: 18.15, height: 13.1, rotationAngle: 1.7, zIndex: 5, imageName: "AnatomyBoneRadiusUlnaRight"),
                AnatomicalBonePiece(id: "hands_r", parentBoneId: "hands", name: "Hands", x: 92.3, y: 54.6, width: 10.07, height: 7.5, rotationAngle: 2.0, zIndex: 6, imageName: "AnatomyBoneHandsFrontalRight"),
                AnatomicalBonePiece(id: "femur_l", parentBoneId: "femur", name: "Femur", x: 36.1, y: 60.8, width: 19.58, height: 20.6, rotationAngle: 9.9, zIndex: 1, imageName: "AnatomyBoneFemurLeft"),
                AnatomicalBonePiece(id: "fibula_tibia_l", parentBoneId: "fibula_tibia", name: "Tibia and Fibula", x: 30.9, y: 81.1, width: 18.55, height: 24.7, rotationAngle: 2.2, zIndex: 7, imageName: "AnatomyBoneFibulaTibiaLeft"),
                AnatomicalBonePiece(id: "feet_l", parentBoneId: "feet", name: "Feet", x: 26.6, y: 94.8, width: 16.41, height: 5.6, rotationAngle: 1.5, zIndex: 8, imageName: "AnatomyBoneFeetFrontalLeft"),
                AnatomicalBonePiece(id: "femur_r", parentBoneId: "femur", name: "Femur", x: 63.9, y: 60.8, width: 19.58, height: 20.6, rotationAngle: -9.9, zIndex: 1, imageName: "AnatomyBoneFemurRight"),
                AnatomicalBonePiece(id: "fibula_tibia_r", parentBoneId: "fibula_tibia", name: "Tibia and Fibula", x: 68.7, y: 81.1, width: 18.67, height: 24.7, rotationAngle: -2.2, zIndex: 7, imageName: "AnatomyBoneFibulaTibiaRight"),
                AnatomicalBonePiece(id: "feet_r", parentBoneId: "feet", name: "Feet", x: 73.4, y: 94.8, width: 16.41, height: 5.6, rotationAngle: -1.5, zIndex: 8, imageName: "AnatomyBoneFeetFrontalRight")
            ]
        case "older-girl":
            return [
                AnatomicalBonePiece(id: "skull", parentBoneId: "skull", name: "Skull", x: 50.0, y: 9.2, width: 36.3, height: 14.4, rotationAngle: 0.0, zIndex: 10, imageName: "AnatomyBoneSkull"),
                AnatomicalBonePiece(id: "spine", parentBoneId: "spine", name: "Spine", x: 50.0, y: 31.6, width: 14.38, height: 34.5, rotationAngle: 0.0, zIndex: 1, imageName: "AnatomyBoneSpineFull"),
                AnatomicalBonePiece(id: "ribcage", parentBoneId: "ribcage", name: "Ribcage", x: 50.0, y: 29.9, width: 68.5, height: 18.0, rotationAngle: 0.0, zIndex: 3, imageName: "AnatomyBoneRibcageFrontal"),
                AnatomicalBonePiece(id: "pelvis", parentBoneId: "pelvis", name: "Pelvis", x: 50.0, y: 49.0, width: 50.45, height: 11.6, rotationAngle: 0.0, zIndex: 2, imageName: "AnatomyBonePelvis"),
                AnatomicalBonePiece(id: "humerus_l", parentBoneId: "humerus", name: "Humerus", x: 16.8, y: 31.8, width: 18.16, height: 16.4, rotationAngle: 2.0, zIndex: 4, imageName: "AnatomyBoneHumerusLeft"),
                AnatomicalBonePiece(id: "radius_ulna_l", parentBoneId: "radius_ulna", name: "Radius and Ulna", x: 10.3, y: 45.0, width: 17.05, height: 12.9, rotationAngle: 1.3, zIndex: 5, imageName: "AnatomyBoneRadiusUlnaLeft"),
                AnatomicalBonePiece(id: "hands_l", parentBoneId: "hands", name: "Hands", x: 6.9, y: 54.4, width: 9.51, height: 7.4, rotationAngle: -2.0, zIndex: 6, imageName: "AnatomyBoneHandsFrontalLeft"),
                AnatomicalBonePiece(id: "humerus_r", parentBoneId: "humerus", name: "Humerus", x: 83.2, y: 31.8, width: 17.75, height: 16.4, rotationAngle: -2.0, zIndex: 4, imageName: "AnatomyBoneHumerusRight"),
                AnatomicalBonePiece(id: "radius_ulna_r", parentBoneId: "radius_ulna", name: "Radius and Ulna", x: 89.7, y: 45.0, width: 17.11, height: 12.9, rotationAngle: -1.3, zIndex: 5, imageName: "AnatomyBoneRadiusUlnaRight"),
                AnatomicalBonePiece(id: "hands_r", parentBoneId: "hands", name: "Hands", x: 93.1, y: 54.4, width: 9.51, height: 7.4, rotationAngle: 2.0, zIndex: 6, imageName: "AnatomyBoneHandsFrontalRight"),
                AnatomicalBonePiece(id: "femur_l", parentBoneId: "femur", name: "Femur", x: 37.9, y: 60.4, width: 19.01, height: 20.9, rotationAngle: 6.6, zIndex: 1, imageName: "AnatomyBoneFemurLeft"),
                AnatomicalBonePiece(id: "fibula_tibia_l", parentBoneId: "fibula_tibia", name: "Tibia and Fibula", x: 36.3, y: 80.9, width: 16.68, height: 24.7, rotationAngle: -0.1, zIndex: 7, imageName: "AnatomyBoneFibulaTibiaLeft"),
                AnatomicalBonePiece(id: "feet_l", parentBoneId: "feet", name: "Feet", x: 33.4, y: 94.8, width: 15.7, height: 5.6, rotationAngle: 1.5, zIndex: 8, imageName: "AnatomyBoneFeetFrontalLeft"),
                AnatomicalBonePiece(id: "femur_r", parentBoneId: "femur", name: "Femur", x: 62.1, y: 60.4, width: 19.01, height: 20.9, rotationAngle: -6.6, zIndex: 1, imageName: "AnatomyBoneFemurRight"),
                AnatomicalBonePiece(id: "fibula_tibia_r", parentBoneId: "fibula_tibia", name: "Tibia and Fibula", x: 63.7, y: 80.9, width: 16.79, height: 24.7, rotationAngle: 0.1, zIndex: 7, imageName: "AnatomyBoneFibulaTibiaRight"),
                AnatomicalBonePiece(id: "feet_r", parentBoneId: "feet", name: "Feet", x: 66.6, y: 94.8, width: 15.7, height: 5.6, rotationAngle: -1.5, zIndex: 8, imageName: "AnatomyBoneFeetFrontalRight")
            ]
        default:
            return []
        }
    }

    private func handleBoneTap(_ boneId: String, boneName: String) {
        if selectedBoneId == boneId {
            let studio = studioDefinition(for: boneId)
            withAnimation(.spring(response: 0.38, dampingFraction: 0.8)) {
                activeStudioOrgan = studio
            }
            HapticManager.shared.lightTap()
        } else {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.72)) {
                selectedBoneId = boneId
            }
            speakBone(boneName)
            HapticManager.shared.lightTap()
        }
    }

    private func speakBone(_ name: String) {
        HapticManager.shared.lightTap()
        let utterance = AVSpeechUtterance(string: name)
        utterance.rate = 0.48
        utterance.pitchMultiplier = 1.08
        speechSynthesizer.stopSpeaking(at: .immediate)
        speechSynthesizer.speak(utterance)
    }

    private func boneLocalUV(piece: AnatomicalBonePiece, point: CGPoint, charLeft: CGFloat, charTop: CGFloat, charW: CGFloat, charHeight: CGFloat) -> (CGFloat, CGFloat) {
        let cx = charLeft + charW * (piece.x / 100.0)
        let cy = charTop + charHeight * (piece.y / 100.0)
        let pw = charW * (piece.width / 100.0)
        let ph = charHeight * (piece.height / 100.0)
        guard pw > 0, ph > 0 else { return (-1, -1) }
        let dx = point.x - cx
        let dy = point.y - cy
        let rad = -piece.rotationAngle * .pi / 180.0
        let cosR = cos(rad)
        let sinR = sin(rad)
        let lx = dx * cosR - dy * sinR
        let ly = dx * sinR + dy * cosR
        return (lx / pw + 0.5, ly / ph + 0.5)
    }

    private func hitTestBoneAtPoint(_ point: CGPoint, charId: String, proxy: GeometryProxy) {
        let charHeight = proxy.size.height * 0.903
        let charCenterX = proxy.size.width * 0.50
        let charCenterY = proxy.size.height * 0.495

        let charAspect = characterAspect(for: charId)
        let charW = charHeight * charAspect
        let charLeft = charCenterX - (charW / 2.0)
        let charTop = charCenterY - (charHeight / 2.0)

        guard charW > 0, charHeight > 0 else { return }
        if point.x < (charLeft - 30) || point.x > (charLeft + charW + 30) ||
           point.y < (charTop - 30) || point.y > (charTop + charHeight + 30) {
            return
        }

        let pieces = skeletonPieces(for: charId).sorted { $0.zIndex > $1.zIndex }

        // Pass 1: exact visible non-transparent pixel under tap
        for piece in pieces {
            let (u, v) = boneLocalUV(piece: piece, point: point, charLeft: charLeft, charTop: charTop, charW: charW, charHeight: charHeight)
            if u >= 0 && u <= 1 && v >= 0 && v <= 1 &&
                AnatomyAlphaHitCache.shared.sampleAlpha(imageName: piece.imageName, u: u, v: v) > 25 {
                handleBoneTap(piece.parentBoneId, boneName: piece.name)
                return
            }
        }

        // Pass 2: forgiving 22pt touch radius finding nearest visible opaque bone
        let radii: [CGFloat] = [6, 12, 18, 22]
        let angles = 12
        for r in radii {
            for a in 0..<angles {
                let theta = (CGFloat(a) / CGFloat(angles)) * .pi * 2
                let samplePt = CGPoint(x: point.x + cos(theta) * r, y: point.y + sin(theta) * r)
                for piece in pieces {
                    let (u, v) = boneLocalUV(piece: piece, point: samplePt, charLeft: charLeft, charTop: charTop, charW: charW, charHeight: charHeight)
                    if u >= 0 && u <= 1 && v >= 0 && v <= 1 &&
                        AnatomyAlphaHitCache.shared.sampleAlpha(imageName: piece.imageName, u: u, v: v) > 25 {
                        handleBoneTap(piece.parentBoneId, boneName: piece.name)
                        return
                    }
                }
            }
        }
    }

    private func handleMuscleTap(_ muscleId: String, muscleName: String) {
        if selectedMuscleId == muscleId {
            let studio = studioDefinition(for: muscleId)
            withAnimation(.spring(response: 0.38, dampingFraction: 0.8)) {
                activeStudioOrgan = studio
            }
            HapticManager.shared.lightTap()
        } else {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.72)) {
                selectedMuscleId = muscleId
            }
            speakBone(muscleName)
            HapticManager.shared.lightTap()
        }
    }

    private func musclePieces(for charId: String) -> [AnatomicalMuscleGroupPiece] {
        switch charId {
        case "younger-girl":
            return [
                AnatomicalMuscleGroupPiece(id: "face_neck", groupId: "face_neck", name: "Facial and Neck Muscles", left: 0.2638, top: 0.0211, width: 0.4724, height: 0.2362, zIndex: 1.0, imageName: "AnatomyMuscularYoungerGirl_face_neck"),
                AnatomicalMuscleGroupPiece(id: "shoulders_left", groupId: "shoulders", name: "Shoulder Muscles", left: 0.1307, top: 0.2436, width: 0.201, height: 0.1158, zIndex: 2.0, imageName: "AnatomyMuscularYoungerGirl_shoulders_left"),
                AnatomicalMuscleGroupPiece(id: "shoulders_right", groupId: "shoulders", name: "Shoulder Muscles", left: 0.6683, top: 0.2436, width: 0.201, height: 0.1158, zIndex: 2.0, imageName: "AnatomyMuscularYoungerGirl_shoulders_right"),
                AnatomicalMuscleGroupPiece(id: "chest", groupId: "chest", name: "Chest Muscles", left: 0.2538, top: 0.2325, width: 0.495, height: 0.1232, zIndex: 3.0, imageName: "AnatomyMuscularYoungerGirl_chest"),
                AnatomicalMuscleGroupPiece(id: "abs", groupId: "abs", name: "Core and Abdominal Muscles", left: 0.2538, top: 0.3419, width: 0.4925, height: 0.2215, zIndex: 6.0, imageName: "AnatomyMuscularYoungerGirl_abs"),
                AnatomicalMuscleGroupPiece(id: "arms_left", groupId: "arms", name: "Arm and Hand Muscles", left: 0.0251, top: 0.3336, width: 0.2563, height: 0.3272, zIndex: 4.0, imageName: "AnatomyMuscularYoungerGirl_arms_left"),
                AnatomicalMuscleGroupPiece(id: "arms_right", groupId: "arms", name: "Arm and Hand Muscles", left: 0.7186, top: 0.3327, width: 0.2563, height: 0.329, zIndex: 4.0, imageName: "AnatomyMuscularYoungerGirl_arms_right"),
                AnatomicalMuscleGroupPiece(id: "thighs_left", groupId: "thighs", name: "Upper Leg Muscles", left: 0.2337, top: 0.4945, width: 0.2663, height: 0.2353, zIndex: 5.0, imageName: "AnatomyMuscularYoungerGirl_thighs_left"),
                AnatomicalMuscleGroupPiece(id: "thighs_right", groupId: "thighs", name: "Upper Leg Muscles", left: 0.5, top: 0.4945, width: 0.2663, height: 0.2353, zIndex: 5.0, imageName: "AnatomyMuscularYoungerGirl_thighs_right"),
                AnatomicalMuscleGroupPiece(id: "calves_feet_left", groupId: "calves_feet", name: "Lower Leg and Foot Muscles", left: 0.2513, top: 0.7178, width: 0.2312, height: 0.273, zIndex: 7.0, imageName: "AnatomyMuscularYoungerGirl_calves_feet_left"),
                AnatomicalMuscleGroupPiece(id: "calves_feet_right", groupId: "calves_feet", name: "Lower Leg and Foot Muscles", left: 0.5201, top: 0.7178, width: 0.2286, height: 0.273, zIndex: 7.0, imageName: "AnatomyMuscularYoungerGirl_calves_feet_right")
            ]
        case "older-boy":
            return [
                AnatomicalMuscleGroupPiece(id: "face_neck", groupId: "face_neck", name: "Facial and Neck Muscles", left: 0.29, top: 0.0191, width: 0.42, height: 0.2063, zIndex: 1.0, imageName: "AnatomyMuscularOlderBoy_face_neck"),
                AnatomicalMuscleGroupPiece(id: "shoulders_left", groupId: "shoulders", name: "Shoulder Muscles", left: 0.06, top: 0.1916, width: 0.2825, height: 0.1476, zIndex: 2.0, imageName: "AnatomyMuscularOlderBoy_shoulders_left"),
                AnatomicalMuscleGroupPiece(id: "shoulders_right", groupId: "shoulders", name: "Shoulder Muscles", left: 0.66, top: 0.1924, width: 0.28, height: 0.1468, zIndex: 2.0, imageName: "AnatomyMuscularOlderBoy_shoulders_right"),
                AnatomicalMuscleGroupPiece(id: "chest", groupId: "chest", name: "Chest Muscles", left: 0.2225, top: 0.1997, width: 0.555, height: 0.1351, zIndex: 3.0, imageName: "AnatomyMuscularOlderBoy_chest"),
                AnatomicalMuscleGroupPiece(id: "abs", groupId: "abs", name: "Core and Abdominal Muscles", left: 0.2175, top: 0.3194, width: 0.565, height: 0.2239, zIndex: 6.0, imageName: "AnatomyMuscularOlderBoy_abs"),
                AnatomicalMuscleGroupPiece(id: "arms_left", groupId: "arms", name: "Arm and Hand Muscles", left: 0.0025, top: 0.3128, width: 0.255, height: 0.3231, zIndex: 4.0, imageName: "AnatomyMuscularOlderBoy_arms_left"),
                AnatomicalMuscleGroupPiece(id: "arms_right", groupId: "arms", name: "Arm and Hand Muscles", left: 0.7425, top: 0.312, width: 0.255, height: 0.3238, zIndex: 4.0, imageName: "AnatomyMuscularOlderBoy_arms_right"),
                AnatomicalMuscleGroupPiece(id: "thighs_left", groupId: "thighs", name: "Upper Leg Muscles", left: 0.1825, top: 0.4743, width: 0.3175, height: 0.2416, zIndex: 5.0, imageName: "AnatomyMuscularOlderBoy_thighs_left"),
                AnatomicalMuscleGroupPiece(id: "thighs_right", groupId: "thighs", name: "Upper Leg Muscles", left: 0.5, top: 0.4743, width: 0.315, height: 0.2416, zIndex: 5.0, imageName: "AnatomyMuscularOlderBoy_thighs_right"),
                AnatomicalMuscleGroupPiece(id: "calves_feet_left", groupId: "calves_feet", name: "Lower Leg and Foot Muscles", left: 0.145, top: 0.7048, width: 0.2975, height: 0.2856, zIndex: 7.0, imageName: "AnatomyMuscularOlderBoy_calves_feet_left"),
                AnatomicalMuscleGroupPiece(id: "calves_feet_right", groupId: "calves_feet", name: "Lower Leg and Foot Muscles", left: 0.56, top: 0.7048, width: 0.295, height: 0.2856, zIndex: 7.0, imageName: "AnatomyMuscularOlderBoy_calves_feet_right")
            ]
        case "older-girl":
            return [
                AnatomicalMuscleGroupPiece(id: "face_neck", groupId: "face_neck", name: "Facial and Neck Muscles", left: 0.2703, top: 0.0176, width: 0.4617, height: 0.2093, zIndex: 1.0, imageName: "AnatomyMuscularOlderGirl_face_neck"),
                AnatomicalMuscleGroupPiece(id: "shoulders_left", groupId: "shoulders", name: "Shoulder Muscles", left: 0.1005, top: 0.1982, width: 0.2512, height: 0.141, zIndex: 2.0, imageName: "AnatomyMuscularOlderGirl_shoulders_left"),
                AnatomicalMuscleGroupPiece(id: "shoulders_right", groupId: "shoulders", name: "Shoulder Muscles", left: 0.6507, top: 0.1982, width: 0.2536, height: 0.141, zIndex: 2.0, imageName: "AnatomyMuscularOlderGirl_shoulders_right"),
                AnatomicalMuscleGroupPiece(id: "chest", groupId: "chest", name: "Chest Muscles", left: 0.244, top: 0.2019, width: 0.5144, height: 0.1358, zIndex: 3.0, imageName: "AnatomyMuscularOlderGirl_chest"),
                AnatomicalMuscleGroupPiece(id: "abs", groupId: "abs", name: "Core and Abdominal Muscles", left: 0.2201, top: 0.3238, width: 0.5622, height: 0.2173, zIndex: 6.0, imageName: "AnatomyMuscularOlderGirl_abs"),
                AnatomicalMuscleGroupPiece(id: "arms_left", groupId: "arms", name: "Arm and Hand Muscles", left: 0.0096, top: 0.312, width: 0.2608, height: 0.3238, zIndex: 4.0, imageName: "AnatomyMuscularOlderGirl_arms_left"),
                AnatomicalMuscleGroupPiece(id: "arms_right", groupId: "arms", name: "Arm and Hand Muscles", left: 0.7321, top: 0.3113, width: 0.2584, height: 0.3231, zIndex: 4.0, imageName: "AnatomyMuscularOlderGirl_arms_right"),
                AnatomicalMuscleGroupPiece(id: "thighs_left", groupId: "thighs", name: "Upper Leg Muscles", left: 0.1866, top: 0.4714, width: 0.3134, height: 0.2416, zIndex: 5.0, imageName: "AnatomyMuscularOlderGirl_thighs_left"),
                AnatomicalMuscleGroupPiece(id: "thighs_right", groupId: "thighs", name: "Upper Leg Muscles", left: 0.5, top: 0.4714, width: 0.3182, height: 0.2416, zIndex: 5.0, imageName: "AnatomyMuscularOlderGirl_thighs_right"),
                AnatomicalMuscleGroupPiece(id: "calves_feet_left", groupId: "calves_feet", name: "Lower Leg and Foot Muscles", left: 0.2273, top: 0.7019, width: 0.244, height: 0.2893, zIndex: 7.0, imageName: "AnatomyMuscularOlderGirl_calves_feet_left"),
                AnatomicalMuscleGroupPiece(id: "calves_feet_right", groupId: "calves_feet", name: "Lower Leg and Foot Muscles", left: 0.5311, top: 0.7019, width: 0.244, height: 0.2893, zIndex: 7.0, imageName: "AnatomyMuscularOlderGirl_calves_feet_right")
            ]
        default: // younger-boy
            return [
                AnatomicalMuscleGroupPiece(id: "face_neck", groupId: "face_neck", name: "Facial and Neck Muscles", left: 0.2608, top: 0.0195, width: 0.4624, height: 0.25, zIndex: 1.0, imageName: "AnatomyMuscularYoungerBoy_face_neck"),
                AnatomicalMuscleGroupPiece(id: "shoulders_left", groupId: "shoulders", name: "Shoulder Muscles", left: 0.1075, top: 0.2472, width: 0.2231, height: 0.1264, zIndex: 2.0, imageName: "AnatomyMuscularYoungerBoy_shoulders_left"),
                AnatomicalMuscleGroupPiece(id: "shoulders_right", groupId: "shoulders", name: "Shoulder Muscles", left: 0.6828, top: 0.2546, width: 0.1882, height: 0.1171, zIndex: 2.0, imageName: "AnatomyMuscularYoungerBoy_shoulders_right"),
                AnatomicalMuscleGroupPiece(id: "chest", groupId: "chest", name: "Chest Muscles", left: 0.2339, top: 0.2407, width: 0.5349, height: 0.1273, zIndex: 3.0, imageName: "AnatomyMuscularYoungerBoy_chest"),
                AnatomicalMuscleGroupPiece(id: "abs", groupId: "abs", name: "Core and Abdominal Muscles", left: 0.2312, top: 0.3541, width: 0.5349, height: 0.2249, zIndex: 6.0, imageName: "AnatomyMuscularYoungerBoy_abs"),
                AnatomicalMuscleGroupPiece(id: "arms_left", groupId: "arms", name: "Arm and Hand Muscles", left: 0.0349, top: 0.3476, width: 0.2043, height: 0.2955, zIndex: 4.0, imageName: "AnatomyMuscularYoungerBoy_arms_left"),
                AnatomicalMuscleGroupPiece(id: "arms_right", groupId: "arms", name: "Arm and Hand Muscles", left: 0.7446, top: 0.3467, width: 0.207, height: 0.2955, zIndex: 4.0, imageName: "AnatomyMuscularYoungerBoy_arms_right"),
                AnatomicalMuscleGroupPiece(id: "thighs_left", groupId: "thighs", name: "Upper Leg Muscles", left: 0.1935, top: 0.5149, width: 0.3065, height: 0.2212, zIndex: 5.0, imageName: "AnatomyMuscularYoungerBoy_thighs_left"),
                AnatomicalMuscleGroupPiece(id: "thighs_right", groupId: "thighs", name: "Upper Leg Muscles", left: 0.5, top: 0.5149, width: 0.2957, height: 0.2212, zIndex: 5.0, imageName: "AnatomyMuscularYoungerBoy_thighs_right"),
                AnatomicalMuscleGroupPiece(id: "calves_feet_left", groupId: "calves_feet", name: "Lower Leg and Foot Muscles", left: 0.1344, top: 0.7249, width: 0.3306, height: 0.2658, zIndex: 7.0, imageName: "AnatomyMuscularYoungerBoy_calves_feet_left"),
                AnatomicalMuscleGroupPiece(id: "calves_feet_right", groupId: "calves_feet", name: "Lower Leg and Foot Muscles", left: 0.5484, top: 0.7249, width: 0.3306, height: 0.2658, zIndex: 7.0, imageName: "AnatomyMuscularYoungerBoy_calves_feet_right")
            ]
        }
    }

    private func hitTestMuscleAtPoint(_ point: CGPoint, charId: String, proxy: GeometryProxy) {
        let charHeight = proxy.size.height * 0.903
        let charCenterX = proxy.size.width * 0.50
        let charCenterY = proxy.size.height * 0.495

        let charAspect = characterAspect(for: charId)
        let charW = charHeight * charAspect
        let charLeft = charCenterX - (charW / 2.0)
        let charTop = charCenterY - (charHeight / 2.0)

        guard charW > 0, charHeight > 0 else { return }
        if point.x < (charLeft - 30) || point.x > (charLeft + charW + 30) ||
           point.y < (charTop - 30) || point.y > (charTop + charHeight + 30) {
            return
        }

        let pieces = musclePieces(for: charId).sorted { $0.zIndex > $1.zIndex }

        // Pass 1: exact visible non-transparent pixel under tap
        for piece in pieces {
            let rect = CGRect(
                x: charLeft + charW * piece.left,
                y: charTop + charHeight * piece.top,
                width: charW * piece.width,
                height: charHeight * piece.height
            )
            if rect.width > 0 && rect.height > 0 {
                let u = (point.x - rect.minX) / rect.width
                let v = (point.y - rect.minY) / rect.height
                if u >= 0 && u <= 1 && v >= 0 && v <= 1 &&
                    AnatomyAlphaHitCache.shared.sampleAlpha(imageName: piece.imageName, u: u, v: v) > 25 {
                    handleMuscleTap(piece.groupId, muscleName: piece.name)
                    return
                }
            }
        }

        // Pass 2: forgiving 22pt touch radius
        let radii: [CGFloat] = [6, 12, 18, 22]
        let angles = 12
        for r in radii {
            for a in 0..<angles {
                let theta = (CGFloat(a) / CGFloat(angles)) * .pi * 2
                let sx = point.x + cos(theta) * r
                let sy = point.y + sin(theta) * r
                for piece in pieces {
                    let rect = CGRect(
                        x: charLeft + charW * piece.left,
                        y: charTop + charHeight * piece.top,
                        width: charW * piece.width,
                        height: charHeight * piece.height
                    )
                    if rect.width > 0 && rect.height > 0 {
                        let u = (sx - rect.minX) / rect.width
                        let v = (sy - rect.minY) / rect.height
                        if u >= 0 && u <= 1 && v >= 0 && v <= 1 &&
                            AnatomyAlphaHitCache.shared.sampleAlpha(imageName: piece.imageName, u: u, v: v) > 25 {
                            handleMuscleTap(piece.groupId, muscleName: piece.name)
                            return
                        }
                    }
                }
            }
        }
    }
    
    private func skinToneColor(for progress: CGFloat) -> Color {
        let t = max(0, min(1, progress))
        let stops: [(CGFloat, (Double, Double, Double))] = [
            (0.00, (250.0/255.0, 214.0/255.0, 166.0/255.0)),
            (0.25, (229.0/255.0, 180.0/255.0, 113.0/255.0)),
            (0.50, (183.0/255.0, 124.0/255.0, 62.0/255.0)),
            (0.75, (119.0/255.0, 69.0/255.0,  29.0/255.0)),
            (1.00, (70.0/255.0,  37.0/255.0,  14.0/255.0))
        ]
        
        for i in 0..<(stops.count - 1) {
            let (sA, colA) = stops[i]
            let (sB, colB) = stops[i + 1]
            if t >= sA && t <= sB {
                let factor = (t - sA) / (sB - sA)
                let r = colA.0 + factor * (colB.0 - colA.0)
                let g = colA.1 + factor * (colB.1 - colA.1)
                let b = colA.2 + factor * (colB.2 - colA.2)
                return Color(red: r, green: g, blue: b)
            }
        }
        let last = stops.last!.1
        return Color(red: last.0, green: last.1, blue: last.2)
    }
    
    @ViewBuilder
    private func systemSelectionCard(proxy: GeometryProxy) -> some View {
        let cardW = proxy.size.width * 0.22
        let cardH = cardW / 1.043
        
        ZStack {
            Image("AnatomySystemBox")
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(width: cardW, height: cardH)
                .shadow(color: Color.black.opacity(0.28), radius: 12, y: 6)
            
            // 4 Quadrant Interactive Buttons
            systemItemButton(
                id: "skeletal",
                imageName: "AnatomySystemIconSkeletal",
                selectedImageName: nil,
                centerX: cardW * 0.287,
                centerY: cardH * 0.384,
                width: cardW * 0.34,
                height: cardH * 0.30
            )
            
            systemItemButton(
                id: "nervous",
                imageName: "AnatomySystemIconNervous",
                selectedImageName: nil,
                centerX: cardW * 0.721,
                centerY: cardH * 0.384,
                width: cardW * 0.34,
                height: cardH * 0.30
            )
            
            systemItemButton(
                id: "muscular",
                imageName: "AnatomySystemIconMuscular",
                selectedImageName: nil,
                centerX: cardW * 0.288,
                centerY: cardH * 0.718,
                width: cardW * 0.35,
                height: cardH * 0.32
            )
            
            systemItemButton(
                id: "organ",
                imageName: "AnatomySystemIconOrgan",
                selectedImageName: "AnatomySystemIconOrganSelected",
                centerX: cardW * 0.732,
                centerY: cardH * 0.724,
                width: cardW * 0.32,
                height: cardH * 0.33
            )
        }
        .frame(width: cardW, height: cardH)
        .position(x: proxy.size.width * 0.83, y: proxy.size.height * 0.23)
        .zIndex(30)
    }

    @ViewBuilder
    private func systemItemButton(
        id: String,
        imageName: String,
        selectedImageName: String?,
        centerX: CGFloat,
        centerY: CGFloat,
        width: CGFloat,
        height: CGFloat
    ) -> some View {
        let isSelected = (selectedSystemId == id)
        let activeImgName = (isSelected && selectedImageName != nil) ? selectedImageName! : imageName
        
        Button(action: {
            withAnimation(.spring(response: 0.32, dampingFraction: 0.7)) {
                if selectedSystemId == id {
                    selectedSystemId = nil
                } else {
                    selectedSystemId = id
                }
                isSystemSelectionSecondary = (selectedSystemId == "organ")
                if selectedSystemId != "organ" {
                    selectedOrganId = nil
                }
                if selectedSystemId != "skeletal" {
                    selectedBoneId = nil
                }
                if selectedSystemId != "muscular" {
                    selectedMuscleId = nil
                }
            }
            HapticManager.shared.lightTap()
        }) {
            ZStack(alignment: .bottomTrailing) {
                Image(activeImgName)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: width, height: height)
                    .scaleEffect(isSelected ? 1.06 : 1.0)
                    .shadow(color: isSelected ? Color(red: 0.88, green: 0.42, blue: 0.42).opacity(0.8) : Color.clear, radius: 10)
                
                if isSelected {
                    ZStack {
                        Circle()
                            .fill(Color.white)
                            .frame(width: 22, height: 22)
                        Circle()
                            .fill(Color(red: 0.88, green: 0.42, blue: 0.42))
                            .frame(width: 18, height: 18)
                        Image(systemName: "checkmark")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(.white)
                    }
                    .shadow(color: Color.black.opacity(0.3), radius: 3, y: 1)
                    .offset(x: 2, y: 2)
                    .transition(.scale)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(PlainButtonStyle())
        .position(x: centerX, y: centerY)
    }
    
    @ViewBuilder
    private func skinToneSliderCard(proxy: GeometryProxy) -> some View {
        let cardWidth = proxy.size.width * 0.128
        let cardHeight = proxy.size.height * 0.48
        let trackWidth = max(24, cardWidth * 0.26)
        let trackHeight = cardHeight * 0.70
        let thumbSize = max(28, trackWidth * 1.15)
        let swatchSize = trackWidth
        
        ZStack {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(Color.white)
                .shadow(color: Color.black.opacity(0.28), radius: 12, y: 6)
            
            VStack(spacing: 0) {
                Text("SKIN TONE")
                    .font(.system(size: 12.5, weight: .heavy))
                    .tracking(1.2)
                    .foregroundColor(Color(hex: "b4b4b4"))
                    .padding(.top, 14)
                
                Spacer(minLength: 4)
                
                GeometryReader { trackGeo in
                    ZStack(alignment: .top) {
                        Capsule()
                            .fill(
                                LinearGradient(
                                    gradient: Gradient(colors: [
                                        Color(hex: "fad6a6"),
                                        Color(hex: "e5b471"),
                                        Color(hex: "b77c3e"),
                                        Color(hex: "77451d"),
                                        Color(hex: "46250e")
                                    ]),
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            .frame(width: trackWidth, height: trackGeo.size.height)
                            .shadow(color: Color.black.opacity(0.18), radius: 2, y: 1)
                            .position(x: trackGeo.size.width / 2, y: trackGeo.size.height / 2)
                        
                        Circle()
                            .fill(Color.white)
                            .frame(width: thumbSize, height: thumbSize)
                            .shadow(color: Color.black.opacity(0.35), radius: isDraggingSkinTone ? 6 : 4, y: isDraggingSkinTone ? 3 : 2)
                            .position(
                                x: trackGeo.size.width / 2,
                                y: skinToneProgress * trackGeo.size.height
                            )
                    }
                    .contentShape(Rectangle())
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { value in
                                isDraggingSkinTone = true
                                hasInteractedWithSkinTone = true
                                let newProgress = max(0, min(1, value.location.y / trackGeo.size.height))
                                skinToneProgress = newProgress
                                HapticManager.shared.selectionChanged()
                            }
                            .onEnded { _ in
                                isDraggingSkinTone = false
                                HapticManager.shared.lightTap()
                            }
                    )
                }
                .frame(width: max(thumbSize, trackWidth), height: trackHeight)
                
                Spacer(minLength: 4)
                
                Circle()
                    .fill(skinToneColor(for: skinToneProgress))
                    .frame(width: swatchSize, height: swatchSize)
                    .overlay(
                        Circle()
                            .stroke(Color.white.opacity(0.7), lineWidth: 1.5)
                    )
                    .shadow(color: Color.black.opacity(0.2), radius: 3, y: 1)
                    .padding(.bottom, 12)
            }
        }
        .frame(width: cardWidth, height: cardHeight)
        .position(x: proxy.size.width * 0.83, y: proxy.size.height * 0.66)
    }
    
    private func soloCharacterImageName(for charId: String) -> String {
        switch charId {
        case "older-boy": return "Character_OlderBoy_Solo"
        case "younger-boy": return "Character_YoungerBoy_Solo"
        case "older-girl": return "Character_OlderGirl_Solo"
        case "younger-girl": return "Character_YoungerGirl_Solo"
        default: return "Character_YoungerBoy_Solo"
        }
    }
    
    private func organLayoutConfig(for charId: String) -> (scale: CGFloat, offsetX: CGFloat, offsetY: CGFloat) {
        switch charId {
        case "older-boy":
            return (scale: 0.550, offsetX: 0.0, offsetY: 0.024)
        case "older-girl":
            return (scale: 0.550, offsetX: 0.0, offsetY: 0.022)
        case "younger-girl":
            return (scale: 0.595, offsetX: 0.0, offsetY: 0.040)
        default: // younger-boy
            return (scale: 0.61, offsetX: 0.002, offsetY: 0.04)
        }
    }
    
    // MARK: - Organ Illustration Studio Definition
    private func studioDefinition(for organId: String) -> OrganStudioItem {
        switch organId {
        case "heart":
            return OrganStudioItem(
                id: "heart",
                name: "Heart",
                isDual: true,
                imageNames: ["AnatomyIllusHeart1", "AnatomyIllusHeart2"],
                labels: ["External View", "Internal Chambers"]
            )
        case "brain":
            return OrganStudioItem(
                id: "brain",
                name: "Brain",
                isDual: true,
                imageNames: ["AnatomyIllusBrain1", "AnatomyIllusBrain2"],
                labels: ["Brain Structure", "Ventricles & Core"]
            )
        case "lungs", "lung":
            return OrganStudioItem(
                id: "lungs",
                name: "Lungs",
                isDual: false,
                imageNames: ["AnatomyIllusLungs"],
                labels: ["Respiratory System"]
            )
        case "liver":
            return OrganStudioItem(
                id: "liver",
                name: "Liver",
                isDual: false,
                imageNames: ["AnatomyIllusLiver"],
                labels: ["Liver Structure"]
            )
        case "stomach":
            return OrganStudioItem(
                id: "stomach",
                name: "Stomach",
                isDual: false,
                imageNames: ["AnatomyIllusStomach"],
                labels: ["Digestive Stomach"]
            )
        case "intestines":
            return OrganStudioItem(
                id: "intestines",
                name: "Intestines",
                isDual: false,
                imageNames: ["AnatomyIllusIntestines"],
                labels: ["Digestive Intestines"]
            )
        case "kidneys":
            return OrganStudioItem(
                id: "kidneys",
                name: "Kidneys",
                isDual: false,
                imageNames: ["AnatomyIllusKidneys"],
                labels: ["Kidneys & Filtration"]
            )
        case "bladder":
            return OrganStudioItem(
                id: "bladder",
                name: "Bladder",
                isDual: false,
                imageNames: ["AnatomyIllusBladder"],
                labels: ["Urinary Bladder"]
            )
        case "thyroid":
            return OrganStudioItem(
                id: "thyroid",
                name: "Thyroid",
                isDual: false,
                imageNames: ["AnatomyIllusThyroid"],
                labels: ["Thyroid & Trachea"]
            )
        case "skull":
            return OrganStudioItem(
                id: "skull",
                name: "Skull",
                isDual: false,
                imageNames: ["AnatomyBoneSkull"],
                labels: ["Skull"]
            )
        case "spine":
            return OrganStudioItem(
                id: "spine",
                name: "Spine",
                isDual: false,
                imageNames: ["AnatomyBoneSpine"],
                labels: ["Spine"]
            )
        case "ribcage":
            return OrganStudioItem(
                id: "ribcage",
                name: "Ribcage",
                isDual: false,
                imageNames: ["AnatomyBoneRibcage"],
                labels: ["Ribcage"]
            )
        case "humerus":
            return OrganStudioItem(
                id: "humerus",
                name: "Humerus",
                isDual: false,
                imageNames: ["AnatomyBoneHumerus"],
                labels: ["Humerus"]
            )
        case "radius_ulna":
            return OrganStudioItem(
                id: "radius_ulna",
                name: "Radius and Ulna",
                isDual: false,
                imageNames: ["AnatomyBoneRadiusUlna"],
                labels: ["Radius and Ulna"]
            )
        case "hands":
            return OrganStudioItem(
                id: "hands",
                name: "Hands",
                isDual: false,
                imageNames: ["AnatomyBoneHands"],
                labels: ["Hands"]
            )
        case "pelvis":
            return OrganStudioItem(
                id: "pelvis",
                name: "Pelvis",
                isDual: false,
                imageNames: ["AnatomyBonePelvis"],
                labels: ["Pelvis"]
            )
        case "femur":
            return OrganStudioItem(
                id: "femur",
                name: "Femur",
                isDual: false,
                imageNames: ["AnatomyBoneFemur"],
                labels: ["Femur"]
            )
        case "fibula_tibia":
            return OrganStudioItem(
                id: "fibula_tibia",
                name: "Tibia and Fibula",
                isDual: false,
                imageNames: ["AnatomyBoneFibulaTibia"],
                labels: ["Tibia and Fibula"]
            )
        case "feet":
            return OrganStudioItem(
                id: "feet",
                name: "Feet",
                isDual: false,
                imageNames: ["AnatomyBoneFeet"],
                labels: ["Feet"]
            )
        case "face_neck":
            return OrganStudioItem(
                id: "face_neck",
                name: "Facial and Neck Muscles",
                isDual: false,
                imageNames: ["AnatomyMuscleFaceNeck"],
                labels: ["Facial and Neck Muscles"]
            )
        case "shoulders":
            return OrganStudioItem(
                id: "shoulders",
                name: "Shoulder Muscles",
                isDual: false,
                imageNames: ["AnatomyMuscleShoulders"],
                labels: ["Shoulder Muscles"]
            )
        case "chest":
            return OrganStudioItem(
                id: "chest",
                name: "Chest Muscles",
                isDual: false,
                imageNames: ["AnatomyMuscleChest"],
                labels: ["Chest Muscles"]
            )
        case "abs":
            return OrganStudioItem(
                id: "abs",
                name: "Core and Abdominal Muscles",
                isDual: false,
                imageNames: ["AnatomyMuscleAbs"],
                labels: ["Core and Abdominal Muscles"]
            )
        case "arms":
            return OrganStudioItem(
                id: "arms",
                name: "Arm and Hand Muscles",
                isDual: false,
                imageNames: ["AnatomyMuscleArms"],
                labels: ["Arm and Hand Muscles"]
            )
        case "thighs":
            return OrganStudioItem(
                id: "thighs",
                name: "Upper Leg Muscles",
                isDual: false,
                imageNames: ["AnatomyMuscleThighs"],
                labels: ["Upper Leg Muscles"]
            )
        case "calves_feet":
            return OrganStudioItem(
                id: "calves_feet",
                name: "Lower Leg and Foot Muscles",
                isDual: false,
                imageNames: ["AnatomyMuscleCalvesFeet"],
                labels: ["Lower Leg and Foot Muscles"]
            )
        default:
            return OrganStudioItem(
                id: organId,
                name: organId.capitalized,
                isDual: false,
                imageNames: ["AnatomyIllusLungs"],
                labels: [organId.capitalized]
            )
        }
    }
    
    // MARK: - Organ Illustration & Drawing Studio View
    private func drawStudioStroke(_ stroke: StudioDrawingStroke, in context: inout GraphicsContext) {
        guard !stroke.points.isEmpty else { return }
        let strokeColor = Color(hex: stroke.color.hex)
        let lineWidth = stroke.lineWidth
        
        if stroke.points.count == 1 {
            let p = stroke.points[0]
            let radius = lineWidth / 2.0
            var dotPath = Path()
            dotPath.addEllipse(in: CGRect(x: p.x - radius, y: p.y - radius, width: radius * 2, height: radius * 2))
            context.fill(dotPath, with: .color(strokeColor))
            return
        }
        
        var path = Path()
        guard let first = stroke.points.first else { return }
        path.move(to: first)
        
        if stroke.points.count == 2 {
            path.addLine(to: stroke.points[1])
        } else {
            // Smooth quadratic bezier spline through midpoints for continuous, buttery-smooth lines!
            for i in 0..<(stroke.points.count - 1) {
                let p0 = stroke.points[i]
                let p1 = stroke.points[i + 1]
                let mid = CGPoint(x: (p0.x + p1.x) / 2.0, y: (p0.y + p1.y) / 2.0)
                path.addQuadCurve(to: mid, control: p0)
            }
            if let last = stroke.points.last {
                path.addLine(to: last)
            }
        }
        
        context.stroke(
            path,
            with: .color(strokeColor),
            style: StrokeStyle(lineWidth: lineWidth, lineCap: .round, lineJoin: .round)
        )
    }
    
    @ViewBuilder
    private func studioDetailView(proxy: GeometryProxy, studio: OrganStudioItem) -> some View {
        let screenW = proxy.size.width
        let screenH = proxy.size.height

        ZStack {
            // Riley Purple Background Base
            Color(red: 89/255, green: 49/255, blue: 186/255)
                .ignoresSafeArea()
            
            // Paper Background 2 Fills Entire Screen
            Image("AnatomyPaperBackground2")
                .resizable()
                .aspectRatio(contentMode: .fill)
                .frame(width: screenW, height: screenH)
                .clipped()
            
            // Organ Illustrations Layer (Strictly Centered on Screen)
            Group {
                if studio.isDual {
                    HStack(spacing: screenW * 0.02) {
                        ForEach(Array(studio.imageNames.enumerated()), id: \.offset) { idx, imgName in
                            Image(imgName)
                                .resizable()
                                .aspectRatio(contentMode: .fit)
                                .frame(maxWidth: screenW * 0.42, maxHeight: screenH * 0.88)
                                .shadow(color: Color.black.opacity(0.18), radius: 14, y: 6)
                        }
                    }
                    .position(x: screenW * 0.50, y: screenH * 0.520)
                } else if let imgName = studio.imageNames.first {
                    Image(imgName)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(maxWidth: screenW * 0.82, maxHeight: screenH * 0.90)
                        .shadow(color: Color.black.opacity(0.18), radius: 14, y: 6)
                        .position(x: screenW * 0.50, y: screenH * 0.520)
                }
            }
            
            // Interactive Drawing Canvas Layer (Renders strokes & captures canvas drag-to-draw)
            Canvas { context, _ in
                for stroke in studioStrokes {
                    drawStudioStroke(stroke, in: &context)
                }
                if let current = currentStroke {
                    drawStudioStroke(current, in: &context)
                }
            }
            .frame(width: screenW, height: screenH)
            .contentShape(Rectangle())
            .coordinateSpace(name: "StudioDrawingSpace")
            .gesture(
                DragGesture(minimumDistance: 0, coordinateSpace: .named("StudioDrawingSpace"))
                    .onChanged { val in
                        let loc = val.location
                        if loc.y > 80 && loc.y < screenH - 20 && !isColorPickerOpen {
                            if currentStroke == nil {
                                currentStroke = StudioDrawingStroke(tool: selectedStudioTool, color: selectedStudioColor, lineWidth: studioStrokeWidth, points: [loc])
                            } else {
                                currentStroke?.points.append(loc)
                            }
                        }
                    }
                    .onEnded { _ in
                        if let stroke = currentStroke {
                            studioStrokes.append(stroke)
                            currentStroke = nil
                        }
                    }
            )
            
            // Bottom Controls Layer
            ZStack {
                let bottomCenterY = screenH - max(52.0, screenH * 0.075)
                let sideMargin = max(95.0, screenW * 0.14)
                
                // Bottom-Left Pencil (Only writing tool, flipped horizontally, centered with slider)
                let pencilSize = min(screenW * 0.11, 88.0)
                Button(action: {
                    HapticManager.shared.lightTap()
                }) {
                    Image("AnatomyToolPencil\(selectedStudioColor.rawValue)")
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(width: pencilSize, height: pencilSize)
                        .scaleEffect(x: -1, y: 1)
                        .shadow(color: Color.black.opacity(0.30), radius: 8, y: 4)
                }
                .buttonStyle(PlainButtonStyle())
                .position(x: sideMargin, y: bottomCenterY)

                // Bottom-Center Pencil Thickness Slider (Liquid Glass Effect, centered horizontally & vertically)
                let sliderPillWidth: CGFloat = min(290.0, max(200.0, screenW * 0.32))
                let sliderPillHeight: CGFloat = 44.0
                let trackInset: CGFloat = 20.0
                let trackWidth: CGFloat = max(100.0, sliderPillWidth - (trackInset * 2.0))
                let minStrokeWidth: CGFloat = 2.0
                let maxStrokeWidth: CGFloat = 22.0
                let strokeRatio = max(0.0, min(1.0, (studioStrokeWidth - minStrokeWidth) / (maxStrokeWidth - minStrokeWidth)))
                let thumbX = trackInset + strokeRatio * trackWidth
                let thumbDiameter: CGFloat = 30.0
                let dotDiameter = 5.0 + strokeRatio * 14.0

                ZStack(alignment: .leading) {
                    // Liquid Glass Pill Container
                    ZStack {
                        // Liquid Translucent Depth
                        Capsule()
                            .fill(
                                LinearGradient(
                                    gradient: Gradient(colors: [
                                        Color.white.opacity(0.48),
                                        Color.white.opacity(0.14),
                                        Color(hex: "ebf5ff").opacity(0.22),
                                        Color.white.opacity(0.38)
                                    ]),
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .background(
                                Capsule()
                                    .fill(.ultraThinMaterial)
                            )
                        
                        // Meniscus Surface Sheen (Gloss highlight across top hemisphere)
                        VStack {
                            Capsule()
                                .fill(
                                    LinearGradient(
                                        gradient: Gradient(colors: [
                                            Color.white.opacity(0.75),
                                            Color.white.opacity(0.20),
                                            Color.white.opacity(0.0)
                                        ]),
                                        startPoint: .top,
                                        endPoint: .bottom
                                    )
                                )
                                .frame(height: sliderPillHeight * 0.46)
                                .padding(.horizontal, 6)
                                .padding(.top, 1.2)
                            Spacer()
                        }
                        .allowsHitTesting(false)
                        
                        // Bottom Caustic Reflection
                        VStack {
                            Spacer()
                            Capsule()
                                .fill(
                                    LinearGradient(
                                        gradient: Gradient(colors: [
                                            Color.white.opacity(0.0),
                                            Color.white.opacity(0.35)
                                        ]),
                                        startPoint: .top,
                                        endPoint: .bottom
                                    )
                                )
                                .frame(height: sliderPillHeight * 0.28)
                                .padding(.horizontal, 12)
                                .padding(.bottom, 1.2)
                        }
                        .allowsHitTesting(false)
                    }
                    .overlay(
                        // Specular Liquid Rim Border
                        Capsule()
                            .stroke(
                                LinearGradient(
                                    gradient: Gradient(colors: [
                                        Color.white.opacity(0.95),
                                        Color.white.opacity(0.45),
                                        Color.white.opacity(0.75)
                                    ]),
                                    startPoint: .top,
                                    endPoint: .bottom
                                ),
                                lineWidth: 1.2
                            )
                    )
                    .shadow(color: Color.black.opacity(0.16), radius: 12, y: 5)
                    .shadow(color: Color.black.opacity(0.08), radius: 3, y: 1)
                    .frame(width: sliderPillWidth, height: sliderPillHeight)
                    
                    // Wedge / Track Image
                    Image("AnatomyThicknessLine")
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(width: trackWidth, height: 18)
                        .opacity(0.88)
                        .offset(x: trackInset)
                        .allowsHitTesting(false)
                    
                    // Draggable Thumb Knob (Liquid Crystal Orb)
                    ZStack {
                        Circle()
                            .fill(
                                RadialGradient(
                                    gradient: Gradient(colors: [
                                        Color.white,
                                        Color(hex: "f6f8fc"),
                                        Color(hex: "e2e8f0")
                                    ]),
                                    center: .topLeading,
                                    startRadius: 2,
                                    endRadius: thumbDiameter
                                )
                            )
                            .overlay(
                                Circle()
                                    .stroke(Color.white.opacity(0.95), lineWidth: 1.0)
                            )
                            .shadow(color: Color.black.opacity(0.25), radius: 5, y: 2)
                        Circle()
                            .fill(Color(hex: selectedStudioColor.hex))
                            .frame(width: dotDiameter, height: dotDiameter)
                            .shadow(color: Color.black.opacity(0.25), radius: 2, y: 1)
                    }
                    .frame(width: thumbDiameter, height: thumbDiameter)
                    .offset(x: thumbX - thumbDiameter / 2.0)
                    .allowsHitTesting(false)
                }
                .frame(width: sliderPillWidth, height: sliderPillHeight)
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { val in
                            let rawX = val.location.x - trackInset
                            let ratio = max(0.0, min(1.0, rawX / trackWidth))
                            studioStrokeWidth = minStrokeWidth + ratio * (maxStrokeWidth - minStrokeWidth)
                            HapticManager.shared.lightTap()
                        }
                )
                .position(x: screenW * 0.50, y: bottomCenterY)
                
                // Bottom-Right Color Picker 1 Button (Pops open into Color Picker 2, centered with slider)
                let pickerSize = min(screenW * 0.10, 82.0)
                Button(action: {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.72)) {
                        isColorPickerOpen.toggle()
                    }
                    HapticManager.shared.lightTap()
                }) {
                    Image("AnatomyColorPicker1")
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(width: pickerSize, height: pickerSize)
                        .shadow(color: Color.black.opacity(0.32), radius: 10, y: 5)
                }
                .buttonStyle(PlainButtonStyle())
                .position(x: screenW - sideMargin, y: bottomCenterY)
                
                // Color Picker 2 Popout Overlay
                if isColorPickerOpen {
                    Color.black.opacity(0.28)
                        .ignoresSafeArea()
                        .onTapGesture {
                            withAnimation(.spring(response: 0.28, dampingFraction: 0.8)) {
                                isColorPickerOpen = false
                            }
                        }
                    
                    let wheelSize = min(screenW * 0.44, screenH * 0.48, 340.0)
                    ZStack {
                        Image("AnatomyColorPicker2")
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .frame(width: wheelSize, height: wheelSize)
                            .shadow(color: Color.black.opacity(0.48), radius: 18, y: 8)
                        
                        // Center close button (taps Color Picker 1 inside wheel)
                        Circle()
                            .fill(Color.clear)
                            .frame(width: wheelSize * 0.48, height: wheelSize * 0.48)
                            .contentShape(Circle())
                            .onTapGesture {
                                withAnimation(.spring(response: 0.28, dampingFraction: 0.8)) {
                                    isColorPickerOpen = false
                                }
                                HapticManager.shared.lightTap()
                            }
                        
                        // Outer Ring Color Tap Areas (12 sectors strictly inset within colored boundaries)
                        ForEach(Array(StudioColor.allCases.enumerated()), id: \.element) { idx, color in
                            let a1 = Angle.degrees(Double(idx * 30) + 3.4)
                            let a2 = Angle.degrees(Double(idx * 30) + 29.6)
                            let sectorShape = AnatomyWheelSectorShape(startAngle: a1, endAngle: a2)
                            
                            sectorShape
                                .fill(selectedStudioColor == color ? Color.white.opacity(0.15) : Color.clear)
                                .overlay(
                                    sectorShape
                                        .stroke(selectedStudioColor == color ? Color.white : Color.clear, lineWidth: 5.0)
                                        .shadow(color: selectedStudioColor == color ? Color.white.opacity(0.95) : Color.clear, radius: 8)
                                        .shadow(color: selectedStudioColor == color ? Color.white.opacity(0.65) : Color.clear, radius: 16)
                                )
                                .contentShape(sectorShape)
                                .onTapGesture {
                                    selectedStudioColor = color
                                    HapticManager.shared.lightTap()
                                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
                                        withAnimation(.spring(response: 0.28, dampingFraction: 0.8)) {
                                            isColorPickerOpen = false
                                        }
                                    }
                                }
                        }
                    }
                    .frame(width: wheelSize, height: wheelSize)
                    .position(x: screenW - sideMargin - wheelSize * 0.35, y: bottomCenterY - wheelSize * 0.35)
                    .transition(.scale(scale: 0.3, anchor: .bottomTrailing).combined(with: .opacity))
                }
            }
            .frame(width: screenW, height: screenH)

            // Top Header Overlay: Game Header Buttons & Sub-Header (Organ Title & Clear Button Raised to Overlap Ribbon)
            ZStack(alignment: .top) {
                // Centered Organ Name & Clear Button (Raised to slightly overlap top ribbon area)
                VStack(spacing: 4) {
                    HStack(spacing: 12) {
                        Text(studio.name)
                            .font(.custom("Roboto-Regular", size: 48))
                            .foregroundColor(Color(hex: "325b72"))
                        
                        Button(action: {
                            HapticManager.shared.lightTap()
                            speakOrgan(studio.name)
                        }) {
                            Image("AnatomyVoiceIcon")
                                .resizable()
                                .aspectRatio(contentMode: .fit)
                                .frame(width: 20, height: 20)
                                .frame(width: 36, height: 36)
                                .background(
                                    LinearGradient(
                                        gradient: Gradient(colors: [
                                            Color(hex: "f6f5f8").opacity(0.94),
                                            Color(hex: "ecebee").opacity(0.90),
                                            Color(hex: "e0dee4").opacity(0.94)
                                        ]),
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                                .clipShape(Circle())
                                .overlay(
                                    Circle()
                                        .stroke(Color.white.opacity(0.65), lineWidth: 1.5)
                                )
                                .shadow(color: Color.black.opacity(0.12), radius: 6, y: 3)
                        }
                        .buttonStyle(BouncyButtonStyle(scaleAmount: 0.94))
                    }
                    
                    Button(action: {
                        studioStrokes.removeAll()
                        currentStroke = nil
                        HapticManager.shared.lightTap()
                    }) {
                        Text("Clear")
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                            .foregroundColor(Color(hex: "7a1852"))
                            .padding(.horizontal, 18)
                            .padding(.vertical, 4)
                            .background(
                                LinearGradient(
                                    gradient: Gradient(colors: [
                                        Color(hex: "f6f5f8").opacity(0.94),
                                        Color(hex: "ecebee").opacity(0.90),
                                        Color(hex: "e0dee4").opacity(0.94)
                                    ]),
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .clipShape(Capsule())
                            .overlay(
                                Capsule()
                                    .stroke(Color.white.opacity(0.65), lineWidth: 1.5)
                            )
                            .shadow(color: Color.black.opacity(0.12), radius: 6, y: 3)
                    }
                    .buttonStyle(BouncyButtonStyle(scaleAmount: 0.95))
                }
                .padding(.top, 16)
                
                // Top Game Header Bar (Back on left; Restart, Sound, Home on right)
                HStack(alignment: .center) {
                    // Back button
                    Button(action: {
                        HapticManager.shared.lightTap()
                        isColorPickerOpen = false
                        activeStudioOrgan = nil
                    }) {
                        HStack(spacing: 6) {
                            Image(systemName: "chevron.left")
                                .font(.system(size: 13, weight: .bold))
                            Text("Back")
                                .font(.system(size: 14, weight: .bold, design: .rounded))
                        }
                        .foregroundColor(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 6)
                        .background(
                            LinearGradient(
                                gradient: Gradient(colors: [
                                    Color(hex: "941262").opacity(0.92),
                                    Color(hex: "7b0350").opacity(0.90),
                                    Color(hex: "630240").opacity(0.94)
                                ]),
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .clipShape(Capsule())
                        .overlay(
                            Capsule()
                                .stroke(Color.white.opacity(0.45), lineWidth: 1.5)
                        )
                        .shadow(color: Color(hex: "4e0434").opacity(0.35), radius: 6, y: 3)
                    }
                    .buttonStyle(BouncyButtonStyle(scaleAmount: 0.95))
                    
                    Spacer()
                    
                    // Right Action Icons (Restart, Sound, Home)
                    HStack(spacing: 12) {
                        Button(action: {
                            HapticManager.shared.lightTap()
                            studioStrokes.removeAll()
                            currentStroke = nil
                            selectedStudioColor = .blue
                            selectedStudioTool = .pencil
                            studioStrokeWidth = 4.5
                            isColorPickerOpen = false
                            speakOrgan(studio.name)
                        }) {
                            Image(systemName: "arrow.counterclockwise")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundColor(.white)
                                .frame(width: 36, height: 36)
                                .background(
                                    LinearGradient(
                                        gradient: Gradient(colors: [
                                            Color(hex: "941262").opacity(0.92),
                                            Color(hex: "7b0350").opacity(0.90),
                                            Color(hex: "630240").opacity(0.94)
                                        ]),
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                                .clipShape(Circle())
                                .overlay(
                                    Circle()
                                        .stroke(Color.white.opacity(0.40), lineWidth: 1.5)
                                )
                                .shadow(color: Color(hex: "4e0434").opacity(0.35), radius: 6, y: 3)
                        }
                        .buttonStyle(BouncyButtonStyle(scaleAmount: 0.95))
                        
                        Button(action: {
                            soundEffectsEnabled.toggle()
                            HapticManager.shared.lightTap()
                        }) {
                            Image(systemName: soundEffectsEnabled ? "speaker.wave.2.fill" : "speaker.slash.fill")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundColor(.white)
                                .frame(width: 36, height: 36)
                                .background(
                                    LinearGradient(
                                        gradient: Gradient(colors: [
                                            Color(hex: "941262").opacity(0.92),
                                            Color(hex: "7b0350").opacity(0.90),
                                            Color(hex: "630240").opacity(0.94)
                                        ]),
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                                .clipShape(Circle())
                                .overlay(
                                    Circle()
                                        .stroke(Color.white.opacity(0.40), lineWidth: 1.5)
                                )
                                .shadow(color: Color(hex: "4e0434").opacity(0.35), radius: 6, y: 3)
                        }
                        .buttonStyle(BouncyButtonStyle(scaleAmount: 0.95))
                        
                        Button(action: {
                            HapticManager.shared.lightTap()
                            isColorPickerOpen = false
                            activeStudioOrgan = nil
                            onBackToHome()
                        }) {
                            Image(systemName: "house.fill")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundColor(.white)
                                .frame(width: 36, height: 36)
                                .background(
                                    LinearGradient(
                                        gradient: Gradient(colors: [
                                            Color(hex: "941262").opacity(0.92),
                                            Color(hex: "7b0350").opacity(0.90),
                                            Color(hex: "630240").opacity(0.94)
                                        ]),
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                                .clipShape(Circle())
                                .overlay(
                                    Circle()
                                        .stroke(Color.white.opacity(0.40), lineWidth: 1.5)
                                )
                                .shadow(color: Color(hex: "4e0434").opacity(0.35), radius: 6, y: 3)
                        }
                        .buttonStyle(BouncyButtonStyle(scaleAmount: 0.95))
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 22)
            }
            .frame(width: screenW, height: screenH, alignment: .top)
        }
        .frame(width: proxy.size.width, height: proxy.size.height)
        .onAppear {
            selectedStudioColor = .blue
            studioStrokeWidth = 4.5
            isColorPickerOpen = false
        }
    }
}

// MARK: - Anatomy Wheel Sector Shape (Strictly Inset Within Color Boundaries)
struct AnatomyWheelSectorShape: Shape {
    var startAngle: Angle
    var endAngle: Angle
    var innerRadiusRatio: CGFloat = 260.5 / 416.0
    var outerRadiusRatio: CGFloat = 412.0 / 416.0
    
    func path(in rect: CGRect) -> Path {
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let maxRadius = min(rect.width, rect.height) / 2.0
        let rIn = maxRadius * innerRadiusRatio
        let rOut = maxRadius * outerRadiusRatio
        
        var path = Path()
        path.addArc(center: center, radius: rOut, startAngle: startAngle, endAngle: endAngle, clockwise: false)
        let endX = center.x + rIn * CGFloat(cos(endAngle.radians))
        let endY = center.y + rIn * CGFloat(sin(endAngle.radians))
        path.addLine(to: CGPoint(x: endX, y: endY))
        path.addArc(center: center, radius: rIn, startAngle: endAngle, endAngle: startAngle, clockwise: true)
        path.closeSubpath()
        return path
    }
}

// MARK: - Conical Stage Dimmer Mask (Matches Theatrical Spotlight Beam Shape)
struct StageDimmerConeMask: Shape {
    var centerX: CGFloat
    
    var animatableData: CGFloat {
        get { centerX }
        set { centerX = newValue }
    }
    
    func path(in rect: CGRect) -> Path {
        var path = Path()
        // Entire stage frame rectangle (covers full screen)
        path.addRect(rect)
        
        // Conical cutout matching the theatrical spotlight beam
        let topW: CGFloat = max(18, rect.width * 0.032)
        let bottomW: CGFloat = max(115, rect.width * 0.185)
        let floorY: CGFloat = rect.height * 0.85
        let floorRx: CGFloat = max(65, rect.width * 0.11)
        let floorRy: CGFloat = max(20, rect.height * 0.036)
        
        var cone = Path()
        cone.move(to: CGPoint(x: centerX - topW, y: 0))
        cone.addLine(to: CGPoint(x: centerX + topW, y: 0))
        cone.addLine(to: CGPoint(x: centerX + bottomW, y: rect.height))
        cone.addLine(to: CGPoint(x: centerX - bottomW, y: rect.height))
        cone.closeSubpath()
        
        var floor = Path()
        floor.addEllipse(in: CGRect(
            x: centerX - floorRx,
            y: floorY - floorRy,
            width: floorRx * 2,
            height: floorRy * 2
        ))
        
        path.addPath(cone)
        path.addPath(floor)
        return path
    }
}

