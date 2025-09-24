import SwiftUI
import UniformTypeIdentifiers

// MARK: - Hover Button
struct HoverGradientButton: View {
    let title: String
    let action: () -> Void
    @State private var isHovered = false
    
    private var buttonBackground: LinearGradient {
        isHovered ?
            LinearGradient(colors: [.blue, .purple],
                           startPoint: .topLeading,
                           endPoint: .bottomTrailing)
        :
            LinearGradient(colors: [.blue.opacity(0.8), .blue.opacity(0.8)],
                           startPoint: .topLeading,
                           endPoint: .bottomTrailing)
    }
    
    var body: some View {
        Button(title) { action() }
            .font(.title2)
            .fontWeight(.semibold)
            .foregroundStyle(.white)
            .padding(.horizontal, 32)
            .padding(.vertical, 16)
            .background(buttonBackground, in: RoundedRectangle(cornerRadius: 16))
            .shadow(color: .black.opacity(0.2), radius: 8, x: 0, y: 4)
            .scaleEffect(isHovered ? 1.05 : 1.0)
            .animation(.easeInOut(duration: 0.2), value: isHovered)
            .onHover { hovering in
                isHovered = hovering
            }
    }
}

// MARK: - Custom Checkbox with White Outline
struct WhiteCheckboxToggleStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        Button(action: { configuration.isOn.toggle() }) {
            HStack {
                RoundedRectangle(cornerRadius: 4)
                    .strokeBorder(Color.white, lineWidth: 2)
                    .background(configuration.isOn ? Color.blue : Color.clear)
                    .frame(width: 20, height: 20)
                    .overlay(
                        Image(systemName: "checkmark")
                            .foregroundColor(.white)
                            .opacity(configuration.isOn ? 1 : 0)
                    )
                configuration.label
            }
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Content View
struct ContentView: View {
    // Mode toggle
    @State private var useLetterGradeMode = false
    
    // Default mode state
    @State private var numCourses = ""
    @State private var numHonors = ""
    @State private var numPoints = ""
    
    // Alternate mode state
    @State private var altNumCourses = ""
    @State private var altGrades: [String] = []
    @State private var altHonors: [Bool] = []
    
    // Results
    @State private var showResults = false
    @State private var errorMessage = ""
    @State private var baseGPA11 = 0.0
    @State private var fullGPA11 = 0.0
    @State private var baseGPA4 = 0.0
    @State private var fullGPA4 = 0.0
    
    // Background
    @State private var backgroundImage: NSImage?
    @State private var showingImagePicker = false
    
    // Credits
    @State private var showingCredits = false
    
    // Reset
    @State private var resetTrigger = UUID()
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // Background
                if let backgroundImage = backgroundImage {
                    Image(nsImage: backgroundImage)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(width: geometry.size.width, height: geometry.size.height)
                        .clipped()
                } else {
                    Color(.controlBackgroundColor)
                }
                
                ScrollView {
                    VStack(spacing: 30) {
                        // Title
                        VStack {
                            Text("GPA Calculator")
                                .font(.largeTitle)
                                .fontWeight(.bold)
                        }
                        .padding(20)
                        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 20))
                        .shadow(color: .black.opacity(0.15), radius: 8, x: 0, y: 4)
                        
                        if useLetterGradeMode {
                            alternateModeView
                        } else {
                            defaultModeView
                        }
                        
                        // Results
                        if showResults {
                            resultsView
                        }
                        
                        Color.clear.frame(height: 50)
                    }
                    .padding()
                    .frame(maxWidth: .infinity)
                }
                
                if showingCredits {
                    creditsView
                }
            }
        }
        .id(resetTrigger)
        .frame(minWidth: 600, minHeight: 500)
        .fileImporter(
            isPresented: $showingImagePicker,
            allowedContentTypes: [.image],
            allowsMultipleSelection: false
        ) { result in
            handleImageSelection(result)
        }
        // Notifications for background + settings
        .onReceive(NotificationCenter.default.publisher(for: NSNotification.Name("SetBackgroundImage"))) { notification in
            if let image = notification.object as? NSImage { backgroundImage = image }
        }
        .onReceive(NotificationCenter.default.publisher(for: NSNotification.Name("ClearBackgroundImage"))) { _ in
            backgroundImage = nil
        }
        .onReceive(NotificationCenter.default.publisher(for: NSNotification.Name("ShowImagePicker"))) { _ in
            showingImagePicker = true
        }
        .onReceive(NotificationCenter.default.publisher(for: NSNotification.Name("ToggleLetterGradeMode"))) { _ in
            useLetterGradeMode.toggle()
        }
        .onReceive(NotificationCenter.default.publisher(for: NSNotification.Name("ShowCredits"))) { _ in
            showingCredits = true
        }
        .onReceive(NotificationCenter.default.publisher(for: NSNotification.Name("ResetApp"))) { _ in
            resetApp()
        }
    }
    
    // MARK: Default Mode
    private var defaultModeView: some View {
        VStack(spacing: 20) {
            Text("Enter Your Information")
                .font(.title2)
                .fontWeight(.semibold)
            
            VStack(spacing: 16) {
                inputRow(label: "Number of Courses:", binding: $numCourses)
                inputRow(label: "Number of Honors:", binding: $numHonors)
                inputRow(label: "Total Points (11-point scale):", binding: $numPoints)
            }
            
            HoverGradientButton(title: "Calculate GPA", action: calculateGPA)
                .padding(.top, 16)
            
            Button("Reset", action: resetApp)
                .font(.headline)
                .foregroundColor(.red)
        }
        .padding(24)
        .frame(width: 380)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 20))
        .shadow(color: .black.opacity(0.15), radius: 8, x: 0, y: 4)
    }
    
    // MARK: Alternate Mode
    private var alternateModeView: some View {
        VStack(spacing: 20) {
            Text("Enter Letter Grades")
                .font(.title2)
                .fontWeight(.semibold)
            
            VStack(spacing: 16) {
                inputRow(label: "Number of Classes:", binding: $altNumCourses, onCommit: setupAltInputs)
                
                ForEach(0..<altGrades.count, id: \.self) { i in
                    HStack(spacing: 12) {
                        Text("Class \(i+1):")
                            .frame(width: 100, alignment: .trailing)
                        
                        TextField("Grade (A, B+, etc.)", text: $altGrades[i])
                            .textFieldStyle(.roundedBorder)
                            .frame(width: 100)
                        
                        Toggle("Honors", isOn: $altHonors[i])
                            .toggleStyle(WhiteCheckboxToggleStyle())
                            .frame(width: 120, alignment: .leading)
                    }
                }
            }
            
            HoverGradientButton(title: "Calculate GPA", action: calculateAltGPA)
                .padding(.top, 16)
            
            Button("Reset", action: resetApp)
                .font(.headline)
                .foregroundColor(.red)
        }
        .padding(24)
        .frame(width: 420)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 20))
        .shadow(color: .black.opacity(0.15), radius: 8, x: 0, y: 4)
    }
    
    // MARK: Results
    private var resultsView: some View {
        VStack(spacing: 24) {
            HStack {
                Image(systemName: "graduationcap.fill")
                    .foregroundStyle(.blue)
                    .font(.title)
                Text("Your Results")
                    .font(.title)
                    .fontWeight(.semibold)
            }
            
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
                ResultCard(title: "Base GPA", subtitle: "11-point scale", value: String(format: "%.2f", baseGPA11), color: .cyan, systemImage: "chart.bar.fill")
                ResultCard(title: "Full GPA", subtitle: "11-point scale", value: String(format: "%.2f", fullGPA11), color: .green, systemImage: "star.fill")
                ResultCard(title: "Base GPA", subtitle: "4-point scale", value: String(format: "%.2f", baseGPA4), color: .orange, systemImage: "chart.bar.fill")
                ResultCard(title: "Full GPA", subtitle: "4-point scale", value: String(format: "%.2f", fullGPA4), color: .pink, systemImage: "star.fill")
            }
            
            // 🔹 New Message if GPA is low
            if fullGPA4 < 3.2 {
                VStack(spacing: 8) {
                    Text("⚠️ Heads up!")
                        .font(.headline)
                        .foregroundStyle(.red)
                    Text("Your GPA is below 3.2 on the 4-point scale. Start searching what colleges you can get into and make a study plan to raise your chances.")
                        .multilineTextAlignment(.center)
                        .font(.body)
                        .foregroundStyle(.secondary)
                }
                .padding(16)
                .frame(maxWidth: .infinity)
                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
                .shadow(color: .black.opacity(0.1), radius: 4, x: 0, y: 2)
                .transition(.opacity.combined(with: .scale))
            }
        }
        .padding(24)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20))
        .shadow(color: .black.opacity(0.15), radius: 8, x: 0, y: 4)
        .transition(.scale.combined(with: .opacity))
    }
 
    
    // MARK: Credits
    private var creditsView: some View {
        VStack(spacing: 20) {
            HStack {
                Spacer()
                Button("X") { showingCredits = false }
                    .font(.headline)
                    .foregroundColor(.red)
            }
            Text("Credits")
                .font(.largeTitle)
                .fontWeight(.bold)
            Text("Copyright © August Price 2025.\nAll Rights Reserved.")
                .multilineTextAlignment(.center)
                .font(.title3)
                .foregroundStyle(.secondary)
        }
        .padding(40)
        .frame(width: 400, height: 220)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 20))
        .shadow(radius: 10)
    }
    
    // MARK: Helper Views
    private func inputRow(label: String, binding: Binding<String>, onCommit: (() -> Void)? = nil) -> some View {
        HStack(spacing: 12) {
            Text(label)
                .foregroundStyle(.secondary)
                .frame(width: 200, alignment: .trailing)
            TextField("Enter value", text: binding, onCommit: { onCommit?() })
                .textFieldStyle(.roundedBorder)
                .frame(width: 120)
        }
    }
    
    // MARK: Logic
    private func calculateGPA() {
        showResults = false
        errorMessage = ""
        
        guard let courses = Int(numCourses), courses > 0 else { return }
        guard let honors = Int(numHonors), honors >= 0, honors <= courses else { return }
        guard let points = Double(numPoints), points >= 0 else { return }
        
        baseGPA11 = points / Double(courses)
        fullGPA11 = (Double(honors * 2) + points) / Double(courses)
        baseGPA4 = baseGPA11 * 4.0 / 11.0
        fullGPA4 = fullGPA11 * 4.0 / 11.0
        
        withAnimation { showResults = true }
    }
    
    private func calculateAltGPA() {
        showResults = false
        errorMessage = ""
        
        let gradeMap: [String: Int] = [
            "A": 11, "A-": 10, "B+": 9, "B": 8, "B-": 7,
            "C+": 6, "C": 5, "C-": 4, "D+": 3, "D": 2, "D-": 1, "F": 0
        ]
        
        let values = altGrades.enumerated().compactMap { i, g -> Double? in
            let trimmed = g.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
            return gradeMap[trimmed].map { Double($0) + (altHonors[i] ? 2.0 : 0.0) }
        }
        
        guard !values.isEmpty else { return }
        
        let sum = values.reduce(0, +)
        baseGPA11 = values.reduce(0, +) / Double(values.count)
        fullGPA11 = sum / Double(values.count)
        baseGPA4 = baseGPA11 * 4.0 / 11.0
        fullGPA4 = fullGPA11 * 4.0 / 11.0
        
        withAnimation { showResults = true }
    }
    
    private func setupAltInputs() {
        guard let count = Int(altNumCourses), count > 0 else { return }
        altGrades = Array(repeating: "", count: count)
        altHonors = Array(repeating: false, count: count)
    }
    
    private func handleImageSelection(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            guard let url = urls.first, let image = NSImage(contentsOf: url) else { return }
            backgroundImage = image
        case .failure(let error):
            print("Error selecting image: \(error)")
        }
    }
    
    private func resetApp() {
        numCourses = ""
        numHonors = ""
        numPoints = ""
        altNumCourses = ""
        altGrades = []
        altHonors = []
        baseGPA11 = 0.0
        fullGPA11 = 0.0
        baseGPA4 = 0.0
        fullGPA4 = 0.0
        showResults = false
        showingCredits = false
        resetTrigger = UUID()
    }
}

// MARK: - Result Card
struct ResultCard: View {
    let title: String
    let subtitle: String
    let value: String
    let color: Color
    let systemImage: String
    
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: systemImage)
                .foregroundStyle(color)
                .font(.title2)
            
            Text(title)
                .font(.headline)
            Text(subtitle)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.title)
                .fontWeight(.bold)
                .foregroundStyle(color)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(color.opacity(0.2), in: RoundedRectangle(cornerRadius: 8))
        }
        .padding(16)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(0.1), radius: 4, x: 0, y: 2)
    }
}

// MARK: - App Entry
@main
struct GPACalculatorApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .commands {
            BackgroundCommands()
            SettingsCommands()
        }
    }
}

// MARK: - Background Menu
struct BackgroundCommands: Commands {
    var body: some Commands {
        CommandMenu("Background") {
            Button("Choose Background Image...") {
                chooseBackgroundImage()
            }
            .keyboardShortcut("b", modifiers: [.command, .shift])
            
            Button("Clear Background") {
                clearBackground()
            }
            .keyboardShortcut("c", modifiers: [.command, .shift])
        }
    }
    
    private func chooseBackgroundImage() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.image]
        panel.allowsMultipleSelection = false
        panel.canChooseFiles = true
        if panel.runModal() == .OK,
           let url = panel.url,
           let image = NSImage(contentsOf: url) {
            NotificationCenter.default.post(name: NSNotification.Name("SetBackgroundImage"), object: image)
        }
    }
    
    private func clearBackground() {
        NotificationCenter.default.post(name: NSNotification.Name("ClearBackgroundImage"), object: nil)
    }
}

// MARK: - Settings Menu
struct SettingsCommands: Commands {
    var body: some Commands {
        CommandMenu("Settings") {
            Button("Toggle Alternate Grade Input Mode") {
                NotificationCenter.default.post(name: NSNotification.Name("ToggleLetterGradeMode"), object: nil)
            }
            Button("Credits") {
                NotificationCenter.default.post(name: NSNotification.Name("ShowCredits"), object: nil)
            }
            Button("Reset App") {
                NotificationCenter.default.post(name: NSNotification.Name("ResetApp"), object: nil)
            }
        }
    }
}

