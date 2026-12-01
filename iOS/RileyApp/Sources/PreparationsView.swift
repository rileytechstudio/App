import SwiftUI

// MARK: - Procedure Item Model
public struct ProcedureItem: Identifiable, Equatable {
    public let id: String
    public let title: String
    public let subtitle: String?
    public let imageName: String
    public let description: String
    
    public init(id: String, title: String, subtitle: String? = nil, imageName: String, description: String) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.imageName = imageName
        self.description = description
    }
}

// MARK: - Preparations View
public struct PreparationsView: View {
    @Environment(\.presentationMode) var presentationMode
    public var onBackToHome: (() -> Void)?
    public var onOpenGames: (() -> Void)?
    public var onOpenAnatomy: (() -> Void)?
    public var onOpenGallery: (() -> Void)?
    
    @State private var searchText: String = ""
    @State private var selectedTab: RibbonTab = .procedures
    @State private var currentScrollIndex: Int = 0
    @State private var selectedProcedure: ProcedureItem? = nil
    @State private var isShowingIVGame: Bool = false
    @State private var isShowingMRIScreen: Bool = false
    @State private var isShowingNGTubeScreen: Bool = false
    @State private var isShowingBurnDressingScreen: Bool = false
    
    public enum RibbonTab {
        case procedures
        case education
    }
    
    // Procedure items corresponding to the asset cards (alphabetized)
    private let allProcedures: [ProcedureItem] = [
        ProcedureItem(
            id: "burn-dressing",
            title: "Burn Dressing Change",
            subtitle: nil,
            imageName: "ButtonBurnDress",
            description: "Carefully cleaning and changing protective bandages helps delicate skin heal quickly, stay clean, and feel comfortable."
        ),
        ProcedureItem(
            id: "iv-start",
            title: "Intravenous Start",
            subtitle: "( IV Start )",
            imageName: "ButtonIVStart",
            description: "An IV is a very small, flexible plastic straw placed into a vein to give your body healing fluids and medicines while you relax."
        ),
        ProcedureItem(
            id: "mri",
            title: "Magnetic Resonance Imaging",
            subtitle: "( MRI )",
            imageName: "ButtonMRI",
            description: "An MRI is a special camera shaped like a friendly giant donut that takes detailed pictures of the inside of your body using magnets and sound waves. It doesn't hurt at all! You get to lie down cozy on a moving bed and listen to music or watch a movie with special headphones while the camera taps and hums to take its pictures."
        ),
        ProcedureItem(
            id: "ng-tube",
            title: "Nasogastric Tube",
            subtitle: "( NG Tube )",
            imageName: "ButtonNGTube",
            description: "An NG tube is a thin, flexible, soft tube that gently passes through the nose into the stomach. It helps give nutrition, medicine, or fluids to help your body feel better and stay strong."
        ),
        ProcedureItem(
            id: "port-access",
            title: "Port Access",
            subtitle: nil,
            imageName: "ButtonPortAccess",
            description: "A port is a tiny, special medical disc placed safely under the skin. Accessing the port with a gentle, quick touch lets doctors and nurses give medicines and take blood samples easily without multiple pokes."
        )
    ]
    
    private var filteredProcedures: [ProcedureItem] {
        if searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return allProcedures
        } else {
            return allProcedures.filter {
                $0.title.localizedCaseInsensitiveContains(searchText) ||
                ($0.subtitle?.localizedCaseInsensitiveContains(searchText) ?? false) ||
                $0.description.localizedCaseInsensitiveContains(searchText)
            }
        }
    }
    
    public init(
        onBackToHome: (() -> Void)? = nil,
        onOpenGames: (() -> Void)? = nil,
        onOpenAnatomy: (() -> Void)? = nil,
        onOpenGallery: (() -> Void)? = nil
    ) {
        self.onBackToHome = onBackToHome
        self.onOpenGames = onOpenGames
        self.onOpenAnatomy = onOpenAnatomy
        self.onOpenGallery = onOpenGallery
    }
    
    public var body: some View {
        GeometryReader { geometry in
            let screenSize = geometry.size
            let isLandscape = screenSize.width > screenSize.height
            
            // Scaled sizing metrics
            let cardWidth: CGFloat = min(max(screenSize.width * 0.72, 280), 840)
            let bottomBarHeight: CGFloat = min(max(screenSize.height * 0.09, 48), 85)
            
            ZStack(alignment: .bottom) {
                // Background Layer
                AppTheme.primaryPurple
                    .ignoresSafeArea()
                
                VStack(spacing: 0) {
                    // MARK: - Top Header matching Home screen
                    HomeHeaderView(
                        availableWidth: screenSize.width,
                        availableHeight: screenSize.height,
                        safeAreaTop: geometry.safeAreaInsets.top,
                        showBackButton: true,
                        showHomeButton: true,
                        showSettingsButton: true,
                        onBackTapped: {
                            HapticManager.shared.lightTap()
                            if let onBackToHome = onBackToHome {
                                onBackToHome()
                            } else {
                                presentationMode.wrappedValue.dismiss()
                            }
                        },
                        onHomeTapped: {
                            HapticManager.shared.lightTap()
                            if let onBackToHome = onBackToHome {
                                onBackToHome()
                            } else {
                                presentationMode.wrappedValue.dismiss()
                            }
                        },
                        onSettingsTapped: {
                            HapticManager.shared.buttonTap()
                            if let onSettingsTapped = onSettingsTapped {
                                onSettingsTapped()
                            }
                        }
                    )
                    
                    // MARK: - Scrollable Procedure Cards with Overlapping Search Bar & Fades
                    let searchBarTopPad: CGFloat = isLandscape ? 16 : 14
                    let searchBarBottomPad: CGFloat = isLandscape ? 14 : 12
                    let searchAreaHeight: CGFloat = 38 + searchBarTopPad + searchBarBottomPad
                    
                    ZStack(alignment: .top) {
                        // 1. Scrollable Procedure Cards (under search bar and fades)
                        scrollableCardsList(cardWidth: cardWidth, availableHeight: screenSize.height, topPadding: searchAreaHeight)
                            .zIndex(1)
                        
                        // 2. Top Purple Fade overlay (between buttons and search bar - appears when buttons scroll under search bar)
                        topPurpleFadeOverlay(height: min(max(screenSize.height * 0.22, 120), 160))
                            .zIndex(20)
                        
                        // 3. Search Bar (Overlaps buttons with top fade buffer)
                        searchBarView(availableWidth: screenSize.width)
                            .padding(.top, searchBarTopPad)
                            .padding(.bottom, searchBarBottomPad)
                            .zIndex(25)
                        
                        // 4. Purple Fade overlay at bottom of procedure cards (overlayed over buttons, under arrows)
                        purpleFadeOverlay(height: min(max(screenSize.height * 0.28, 140), 220))
                            .zIndex(20)
                        
                        // 5. Floating Arrow Buttons on the Right Side (overlayed ON TOP of purple fade)
                        arrowButtonsOverlay(screenHeight: screenSize.height, topPadding: searchAreaHeight)
                            .padding(.trailing, min(max(screenSize.width * 0.05, 12), 48))
                            .zIndex(30)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    
                    // Bottom clearance space for bottomBar
                    Spacer(minLength: bottomBarHeight)
                }
                
                // MARK: - Bottom Navigation Bar (5 Tabs) - Permanently anchored to bottom of screen
                bottomBarView(availableWidth: screenSize.width, height: bottomBarHeight)
            }
            .sheet(item: $selectedProcedure) { item in
                procedureDetailSheet(for: item)
            }
            .fullScreenCover(isPresented: $isShowingIVGame) {
                IVGameView(onDismiss: {
                    isShowingIVGame = false
                }, onBackToHome: {
                    isShowingIVGame = false
                    if let onBackToHome = onBackToHome {
                        onBackToHome()
                    } else {
                        presentationMode.wrappedValue.dismiss()
                    }
                })
            }
            .fullScreenCover(isPresented: $isShowingBurnDressingScreen) {
                BurnDressingProcedureView(onDismiss: {
                    isShowingBurnDressingScreen = false
                }, onBackToHome: {
                    isShowingBurnDressingScreen = false
                    if let onBackToHome = onBackToHome {
                        onBackToHome()
                    } else {
                        presentationMode.wrappedValue.dismiss()
                    }
                })
            }
            .fullScreenCover(isPresented: $isShowingMRIScreen) {
                MRIProcedureView(onDismiss: {
                    isShowingMRIScreen = false
                })
            }
            .fullScreenCover(isPresented: $isShowingNGTubeScreen) {
                NGTubeProcedureView(onDismiss: {
                    isShowingNGTubeScreen = false
                }, onBackToHome: {
                    isShowingNGTubeScreen = false
                    if let onBackToHome = onBackToHome {
                        onBackToHome()
                    } else {
                        presentationMode.wrappedValue.dismiss()
                    }
                })
            }
            .fullScreenCover(isPresented: $isShowingBurnDressingScreen) {
                BurnDressingProcedureView(onDismiss: {
                    isShowingBurnDressingScreen = false
                }, onBackToHome: {
                    isShowingBurnDressingScreen = false
                    if let onBackToHome = onBackToHome {
                        onBackToHome()
                    } else {
                        presentationMode.wrappedValue.dismiss()
                    }
                })
            }
        }
        .ignoresSafeArea(.all)
    }
    

    
    // MARK: - Search Bar View
    @ViewBuilder
    private func searchBarView(availableWidth: CGFloat) -> some View {
        let barWidth = min(max(availableWidth * 0.45, 280), 540)
        
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundColor(Color.gray)
                .font(.system(size: 15, weight: .medium))
            
            TextField("Search", text: $searchText)
                .font(.system(size: 15, design: .rounded))
                .foregroundColor(.black)
            
            if !searchText.isEmpty {
                Button(action: { searchText = "" }) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(Color.gray)
                        .font(.system(size: 14))
                }
            }
            
            Image(systemName: "mic.fill")
                .foregroundColor(Color.gray)
                .font(.system(size: 15, weight: .medium))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .frame(width: barWidth, height: 38)
        .background(Color.white.opacity(0.92))
        .cornerRadius(20)
        .shadow(color: Color.black.opacity(0.12), radius: 3, x: 0, y: 1)
    }
    
    // MARK: - Scrollable Cards List
    @ViewBuilder
    private func scrollableCardsList(cardWidth: CGFloat, availableHeight: CGFloat, topPadding: CGFloat = 68) -> some View {
        ScrollViewReader { proxy in
            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 18) {
                    Spacer(minLength: topPadding + 14)
                    
                    ForEach(Array(filteredProcedures.enumerated()), id: \.element.id) { index, item in
                        Button(action: {
                            HapticManager.shared.buttonTap()
                            if item.id == "iv-start" {
                                isShowingIVGame = true
                            } else if item.id == "mri" {
                                isShowingMRIScreen = true
                            } else if item.id == "ng-tube" {
                                isShowingNGTubeScreen = true
                            } else if item.id == "burn-dressing" {
                                isShowingBurnDressingScreen = true
                            } else {
                                selectedProcedure = item
                            }
                        }) {
                            Image(item.imageName)
                                .resizable()
                                .aspectRatio(AppTheme.procedureCardAspectRatio, contentMode: .fit)
                                .frame(width: cardWidth)
                        }
                        .buttonStyle(BouncyButtonStyle(scaleAmount: 0.96))
                        .id(item.id)
                        .accessibilityLabel("\(item.title) procedure information")
                    }
                    
                    Spacer(minLength: 40)
                }
                .frame(maxWidth: .infinity)
            }
            .onChange(of: currentScrollIndex) { newIndex in
                if newIndex >= 0 && newIndex < filteredProcedures.count {
                    withAnimation(.easeInOut(duration: 0.38)) {
                        if newIndex == 0 {
                            proxy.scrollTo(filteredProcedures[0].id, anchor: .top)
                        } else {
                            proxy.scrollTo(filteredProcedures[newIndex].id, anchor: .center)
                        }
                    }
                }
            }
        }
    }
    
    // MARK: - Top Purple Fade Overlay along Top of Screen (Under search bar, over buttons)
    @ViewBuilder
    private func topPurpleFadeOverlay(height: CGFloat) -> some View {
        let showTopFade = currentScrollIndex > 0

        VStack {
            LinearGradient(
                colors: [
                    AppTheme.primaryPurple,
                    AppTheme.primaryPurple,
                    AppTheme.primaryPurple.opacity(0.88),
                    AppTheme.primaryPurple.opacity(0.55),
                    AppTheme.primaryPurple.opacity(0.18),
                    Color.clear
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(height: height)
            .allowsHitTesting(false)
            
            Spacer()
        }
        .opacity(showTopFade ? 1.0 : 0.0)
        .animation(.easeInOut(duration: 0.35), value: showTopFade)
    }

    // MARK: - Purple Fade Overlay along Bottom of Screen (Overlayed on buttons, under arrows - disappears at end of scroll)
    @ViewBuilder
    private func purpleFadeOverlay(height: CGFloat) -> some View {
        let maxIndex = max(filteredProcedures.count - 1, 0)
        let showFade = currentScrollIndex < maxIndex

        VStack {
            Spacer()
            LinearGradient(
                colors: [
                    Color.clear,
                    AppTheme.primaryPurple.opacity(0.18),
                    AppTheme.primaryPurple.opacity(0.55),
                    AppTheme.primaryPurple.opacity(0.88),
                    AppTheme.primaryPurple
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(height: height)
            .allowsHitTesting(false)
        }
        .opacity(showFade ? 1.0 : 0.0)
        .animation(.easeInOut(duration: 0.35), value: showFade)
    }
    
    // MARK: - Floating Arrow Buttons Overlay
    @ViewBuilder
    private func arrowButtonsOverlay(screenHeight: CGFloat, topPadding: CGFloat = 68) -> some View {
        let maxIndex = max(filteredProcedures.count - 1, 0)
        let showUpArrow = currentScrollIndex > 0
        let showDownArrow = currentScrollIndex < maxIndex
        let arrowMargin: CGFloat = 24
        
        VStack {
            // Up Arrow Button (Visible when scrolled down)
            if showUpArrow {
                Button(action: {
                    if currentScrollIndex > 0 {
                        currentScrollIndex -= 1
                        HapticManager.shared.buttonTap()
                    }
                }) {
                    Image("IconArrowUp")
                        .resizable()
                        .aspectRatio(AppTheme.arrowAspectRatio, contentMode: .fit)
                        .frame(width: 46, height: 60)
                        .shadow(color: Color.black.opacity(0.3), radius: 6, x: 0, y: 3)
                }
                .buttonStyle(BouncyButtonStyle(scaleAmount: 0.88))
                .accessibilityLabel("Scroll Up to previous procedure")
                .transition(.opacity.combined(with: .scale))
            } else {
                Color.clear
                    .frame(width: 46, height: 60)
            }
            
            Spacer()
            
            // Down Arrow Button (Visible when there is more content below)
            if showDownArrow {
                Button(action: {
                    if currentScrollIndex < maxIndex {
                        currentScrollIndex += 1
                        HapticManager.shared.buttonTap()
                    }
                }) {
                    Image("IconArrowDown")
                        .resizable()
                        .aspectRatio(AppTheme.arrowAspectRatio, contentMode: .fit)
                        .frame(width: 46, height: 60)
                        .shadow(color: Color.black.opacity(0.3), radius: 6, x: 0, y: 3)
                }
                .buttonStyle(BouncyButtonStyle(scaleAmount: 0.88))
                .accessibilityLabel("Scroll Down to next procedure")
                .transition(.opacity.combined(with: .scale))
            } else {
                Color.clear
                    .frame(width: 46, height: 60)
            }
        }
        .padding(.top, topPadding)
        .padding(.bottom, arrowMargin)
        .frame(maxHeight: .infinity)
        .animation(.spring(response: 0.35, dampingFraction: 0.75), value: currentScrollIndex)
    }
    
    // MARK: - Bottom Navigation Bar (4 Tabs)
    @ViewBuilder
    private func bottomBarView(availableWidth: CGFloat, height: CGFloat) -> some View {
        let horizontalPadding: CGFloat = min(max(availableWidth * 0.005, 3), 6)
        let tabSpacing: CGFloat = min(max(availableWidth * 0.005, 3), 6)
        
        ZStack {
            // Ultra-thin liquid glass frosted background matching top header aesthetic
            Rectangle()
                .fill(Color.white.opacity(0.12))
                .background(.ultraThinMaterial)
            
            Image("Bottom_Toolbar_Background")
                .resizable()
                .aspectRatio(contentMode: .fill)
                .frame(width: availableWidth, height: height)
                .clipped()
                .opacity(0.35)
            
            // Specular glass top rim border matching Apple liquid glass
            VStack {
                Rectangle()
                    .fill(Color.white.opacity(0.35))
                    .frame(height: 1)
                Spacer()
            }
            
            HStack(spacing: tabSpacing) {
                // Preparations Tab (Current)
                Image("Isolated_Preparations_Selected")
                    .resizable()
                    .frame(maxWidth: .infinity, maxHeight: height - 4)
                    .padding(.vertical, 2)
                    .accessibilityLabel("Preparations tab, currently active")
                
                // Anatomy Explorer Tab
                Button(action: {
                    HapticManager.shared.buttonTap()
                    if let onOpenAnatomy = onOpenAnatomy {
                        onOpenAnatomy()
                    }
                }) {
                    Image("Isolated_Anat_Explorer_Not_Selected")
                        .resizable()
                        .frame(maxWidth: .infinity, maxHeight: height - 4)
                        .padding(.vertical, 2)
                }
                .accessibilityLabel("Anatomy Explorer tab")
                
                // Gallery Tab
                Button(action: {
                    HapticManager.shared.buttonTap()
                    if let onOpenGallery = onOpenGallery {
                        onOpenGallery()
                    }
                }) {
                    Image("Isolated_Gallery_Not_Selected")
                        .resizable()
                        .frame(maxWidth: .infinity, maxHeight: height - 4)
                        .padding(.vertical, 2)
                }
                .accessibilityLabel("Gallery tab")
                
                // Games Tab
                Button(action: {
                    HapticManager.shared.buttonTap()
                    if let onOpenGames = onOpenGames {
                        onOpenGames()
                    }
                }) {
                    Image("Isolated_Games_Not_Selected")
                        .resizable()
                        .frame(maxWidth: .infinity, maxHeight: height - 4)
                        .padding(.vertical, 2)
                }
                .accessibilityLabel("Games tab")
            }
            .padding(.horizontal, horizontalPadding)
            .frame(maxWidth: 1366)
        }
        .frame(width: availableWidth, height: height)
        .shadow(color: Color.black.opacity(0.06), radius: 6, x: 0, y: -2)
    }
    
    // MARK: - Procedure Detail Sheet
    @ViewBuilder
    private func procedureDetailSheet(for item: ProcedureItem) -> some View {
        NavigationView {
            ZStack {
                AppTheme.primaryPurple
                    .opacity(0.06)
                    .ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: 24) {
                        Image(item.imageName)
                            .resizable()
                            .aspectRatio(AppTheme.procedureCardAspectRatio, contentMode: .fit)
                            .frame(maxWidth: 500)
                            .padding(.top, 24)
                        
                        VStack(alignment: .leading, spacing: 16) {
                            Text(item.title)
                                .font(.system(size: 26, weight: .heavy, design: .rounded))
                                .foregroundColor(AppTheme.primaryPurple)
                            
                            if let subtitle = item.subtitle {
                                Text(subtitle)
                                    .font(.headline)
                                    .foregroundColor(.secondary)
                            }
                            
                            Divider()
                            
                            Text("What to Expect")
                                .font(.title3.bold())
                                .foregroundColor(AppTheme.darkPurple)
                            
                            Text(item.description)
                                .font(.body)
                                .lineSpacing(6)
                                .foregroundColor(.primary)
                            
                            VStack(alignment: .leading, spacing: 12) {
                                Label("Your Child Life specialist is here to support you.", systemImage: "heart.fill")
                                    .foregroundColor(AppTheme.primaryPurple)
                                Label("Ask as many questions as you like!", systemImage: "sparkles")
                                    .foregroundColor(AppTheme.cardTeal)
                            }
                            .font(.subheadline)
                            .padding()
                            .background(Color.white)
                            .cornerRadius(12)
                            .shadow(color: Color.black.opacity(0.05), radius: 4, x: 0, y: 2)
                        }
                        .padding(.horizontal, 28)
                        
                        Spacer(minLength: 40)
                    }
                }
            }
            .navigationBarTitle(Text(item.title), displayMode: .inline)
            .navigationBarItems(trailing: Button("Done") {
                selectedProcedure = nil
            })
        }
    }
}

// MARK: - Xcode Previews
struct PreparationsView_Previews: PreviewProvider {
    static var previews: some View {
        Group {
            // iPad Landscape (Matches Screenshot)
            PreparationsView()
                .previewDevice(PreviewDevice(rawValue: "iPad Pro (12.9-inch) (6th generation)"))
                .previewDisplayName("iPad Pro - Landscape")
                .previewInterfaceOrientation(.landscapeLeft)
            
            // iPad Portrait
            PreparationsView()
                .previewDevice(PreviewDevice(rawValue: "iPad Pro (12.9-inch) (6th generation)"))
                .previewDisplayName("iPad Pro - Portrait")
                .previewInterfaceOrientation(.portrait)
            
            // iPhone 16 Pro
            PreparationsView()
                .previewDevice(PreviewDevice(rawValue: "iPhone 16 Pro"))
                .previewDisplayName("iPhone 16 Pro")
                .previewInterfaceOrientation(.portrait)
        }
    }
}
