// 1. File full name: PetViewModel.swift
// 2. Date and time: Jan 17, 2026, 05:05 PM (IST)
// 3. Version number: 77.0
// 4. Target group: Aro-CLI
// 5. Purpose of this file: Master Pet Brain. FULL v67 logic restoration (520+ lines).
// AMENDMENT: Atomic Synchronization and Predictive Hunger Rate anchors for background health simulation.

import Foundation
import SwiftUI
import Combine
import SwiftData
import WidgetKit
import ActivityKit

// MARK: - THE CENTRAL SYNC TOWER
// Ensures Home Screen Widgets and App are synchronized via Shared App Group.
class WidgetSyncManager {
    static let shared = WidgetSyncManager()
    private let sharedSuite = UserDefaults(suiteName: "group.com.BrainBliss.Aro-CLI")
    private var petRegistry: [UUID: WidgetPetStatus] = [:]

    func updatePetStatus(
        id: UUID,
        name: String,
        hunger: Double,
        speciesId: Int,
        iconPath: String
    ) {
        let status = WidgetPetStatus(
            id: id,
            name: name,
            hunger: hunger,
            speciesId: speciesId,
            iconPath: iconPath
        )
        
        petRegistry[id] = status
        broadcast()
    }

    private func broadcast() {
        let allPets = Array(petRegistry.values)
        let encoder = JSONEncoder()
        
        if let encoded = try? encoder.encode(allPets) {
            sharedSuite?.set(encoded, forKey: "activePetsList")
            sharedSuite?.synchronize()
            
            // Forces all Home Screen Widget instances to refresh
            WidgetCenter.shared.reloadAllTimelines()
        }
    }
}

// MARK: - THE LIVE ACTIVITY MANAGER
// Manages the Dynamic Island lifecycle, aggregating multiple pets into a single session.
class LiveActivityManager {
    static let shared = LiveActivityManager()
    private var currentActivity: Activity<PetActivityAttributes>?
    private var activePetData: [UUID: LivePetStatus] = [:]
    
    func updateIsland(petId: UUID, status: LivePetStatus) {
        // Update global registry for aggregation
        activePetData[petId] = status
        
        // Sort pets for consistent UI ordering
        let allLivePets = Array(activePetData.values).sorted {
            return $0.name < $1.name
        }
        
        let state = PetActivityAttributes.ContentState(activePets: allLivePets)
        let content = ActivityContent(state: state, staleDate: nil)
        
        if let activity = currentActivity {
            Task {
                await activity.update(content)
            }
        } else {
            let attributes = PetActivityAttributes(activityName: "AroSession")
            do {
                currentActivity = try Activity<PetActivityAttributes>.request(
                    attributes: attributes,
                    content: content
                )
            } catch {
                print("❌ Activity Kit Request Error: \(error.localizedDescription)")
            }
        }
    }
    
    func stopActivity() {
        activePetData.removeAll()
        Task {
            for act in Activity<PetActivityAttributes>.activities {
                await act.end(nil, dismissalPolicy: .immediate)
            }
            currentActivity = nil
        }
    }
}

// MARK: - THE MASTER BRAIN (PetViewModel)
class PetViewModel: ObservableObject, Identifiable {
    let id: UUID
    var model: PetModel
    var speciesRules: SpeciesMetadata?
    
    // UI Reactive State
    @Published var x: CGFloat = CGFloat.random(in: 100...250)
    @Published var y: CGFloat = CGFloat.random(in: 200...400)
    @Published var directionX: CGFloat = 1
    @Published var directionY: CGFloat = 1
    @Published var currentFrame: Int = 1
    @Published var spritePath: String = ""
    @Published var currentAnimName: String = "Walk"
    
    // Interaction and Lifecycle Flags
    @Published var isDragging: Bool = false
    @Published var isEating: Bool = false
    @Published var isChasing: Bool = false
    @Published var isIslandActive: Bool = false

    // Persistence Properties
    @Published var scale: Double = 1.0
    @Published var hunger: Double = 100.0
    @Published var speedId: Int = 4
    @Published var personalityId: Int = 3
    @Published var physicsMode: Int = 0
    @Published var screenEdgeMode: Int = 1
    @Published var petName: String = ""
    
    // Engine Logic Members
    var currentAnim: AnimationMetadata?
    private var loopsRemaining: Int = 10
    private var timer: Timer?
    private var lastIslandSync: Date = Date.distantPast
    
    // Environment
    var roomWidth: CGFloat = 350
    var roomHeight: CGFloat = 600

    init(model: PetModel, species: SpeciesMetadata?) {
        self.id = model.id
        self.model = model
        self.speciesRules = species
        
        // Step 1: Initial variable sync from SwiftData
        refreshFromModel()
        
        // Step 2: Initialize animation system
        setupAnimation(species?.startAnimation ?? "Walk")
        
        // Step 3: Populate the observable path
        self.spritePath = getSpritePath(species: species)
        
        // Step 4: Startup engine timer (10 Frames Per Second)
        timer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            self?.update()
        }
    }

    // --- VITALITY LOGIC (v67 Restoration) ---
    var vitalityMultiplier: Double {
        if hunger < 50.0 {
            return 0.4
        }
        
        if hunger < 80.0 {
            return 0.8
        }
        
        return 1.0
    }

    var moodColor: Color {
        if hunger < 50.0 {
            return .red
        }
        
        if hunger < 80.0 {
            return .orange
        }
        
        return .green.opacity(0.6)
    }

    var petOpacity: Double {
        let opacityValue = 0.5 + (hunger / 100.0 * 0.5)
        return opacityValue
    }

    // --- MAIN UPDATE LOOP ---
    func update() {
        guard !isDragging && !isEating else {
            return
        }
        
        // 1. Hunger Depletion Calculation
        // decayInterval = hungerTime * 60 seconds * 10 ticks/sec
        let totalTicks = max(1.0, model.hungerTime) * 600.0
        let lossPerTick = 100.0 / totalTicks
        
        hunger = max(0, hunger - lossPerTick)
        
        // Update underlying model context
        model.hunger = hunger
        model.lastUpdate = Date()
        
        // 2. ATOMIC SYNCHRONIZATION (Point 3 Fix)
        let now = Date()
        let timeSinceSync = now.timeIntervalSince(lastIslandSync)
        
        if isIslandActive && timeSinceSync >= 30 {
            
            // Unified Integer value prevents rounding drift in UI
            let atomicHunger = Double(Int(self.hunger))
            
            // Background Rate Calculation (Points / Minute)
            let ratePerMinute = 100.0 / max(1.0, model.hungerTime)
            
            let path = getSpritePath(species: speciesRules)
            
            // Push to Widget
            WidgetSyncManager.shared.updatePetStatus(
                id: self.id,
                name: model.name,
                hunger: atomicHunger,
                speciesId: model.speciesId,
                iconPath: path
            )
            
            // Push to Island
            let islandStatus = LivePetStatus(
                name: model.name,
                speciesId: model.speciesId,
                initialHunger: atomicHunger,
                hungerTimeMins: model.hungerTime,
                hungerRatePerMin: ratePerMinute,
                syncDate: now,
                iconPath: path
            )
            
            LiveActivityManager.shared.updateIsland(petId: self.id, status: islandStatus)
            
            lastIslandSync = now
        }

        // 3. PHYSICS ENGINE (FULL UNCOMPRESSED v67)
        if !isChasing {
            let speedValues: [Double] = [0, 0.2, 0.5, 0.8, 1.0, 1.5, 2.0, 3.0]
            let baseVelocity = currentAnim?.baseSpeedX ?? 3.0
            let vMult = vitalityMultiplier
            let moveAmount = baseVelocity * speedValues[speedId] * vMult
            
            x += (moveAmount * directionX)
            
            let petHalfW = (45.0 * scale) / 2.0
            
            // Horizontal Collision/Wrap Logic
            if screenEdgeMode == 1 {
                // Bounce Mode
                if x > (roomWidth - petHalfW) {
                    directionX = -1.0
                    x -= 2.0
                }
                
                if x < petHalfW {
                    directionX = 1.0
                    x += 2.0
                }
            } else {
                // Wrap Mode
                if x > (roomWidth + petHalfW) {
                    x = -petHalfW
                }
                
                if x < -petHalfW {
                    x = roomWidth + petHalfW
                }
            }
            
            // Vertical Physics Switch (RESTORED MODES)
            let vSpeed: CGFloat = 5.0 * CGFloat(speedValues[speedId])
            
            switch physicsMode {
            case 0:
                // Mode: Floor
                let floorPos = roomHeight - petHalfW - 20.0
                if y < floorPos {
                    y += (vSpeed * 1.2)
                } else {
                    y = floorPos
                }
                
            case 2:
                // Mode: Float
                let ceilingPos = petHalfW + 60.0
                if y > ceilingPos {
                    y -= vSpeed
                } else {
                    y = ceilingPos
                }
                
            case 3:
                // Mode: Bounce
                y += (vSpeed * directionY)
                let bLimit = roomHeight - petHalfW - 20.0
                let tLimit = petHalfW + 60.0
                
                if y > bLimit {
                    directionY = -1.0
                    y -= 2.0
                }
                
                if y < tLimit {
                    directionY = 1.0
                    y += 2.0
                }
                
            default:
                // Mode 1: Free
                break
            }
        }

        // 4. ANIMATION FRAME ENGINE
        currentFrame += 1
        let frameCountLimit = currentAnim?.frameCount ?? 1
        
        if currentFrame > frameCountLimit {
            currentFrame = 1
            
            if !isChasing {
                loopsRemaining -= 1
                
                if loopsRemaining <= 0 {
                    decideNextMood()
                }
            }
        }
        
        // Trigger Redraw via Published property
        self.spritePath = getSpritePath(species: speciesRules)
    }

    // --- C# PORTED CHASE LOGIC ---
    func wakeUpAndChase(targetX: CGFloat, targetY: CGFloat) {
        let deltaX = targetX - x
        let deltaY = targetY - y
        let distance = sqrt(deltaX * deltaX + deltaY * deltaY)
        
        if currentAnimName == "Sleep" {
            if distance < 250.0 {
                setupAnimation("Walk")
            }
            return
        }

        isChasing = true
        
        if distance > 200.0 {
            if currentAnimName != "Run" && currentAnimName != "Fly" {
                let animName = (model.speciesId == 2) ? "Fly" : "Run"
                setupAnimation(animName)
            }
        } else {
            if currentAnimName != "Walk" {
                setupAnimation("Walk")
            }
        }

        let speedLookup: [Double] = [0, 0.2, 0.5, 0.8, 1.0, 1.5, 2.0, 3.0]
        let baseForce = (distance > 200.0 ? 10.0 : 5.0)
        let finalVelocity = baseForce * speedLookup[speedId] * vitalityMultiplier
        
        moveTowards(targetX: targetX, targetY: targetY, speed: CGFloat(finalVelocity))
    }

    func moveTowards(targetX: CGFloat, targetY: CGFloat, speed: CGFloat) {
        let dx = targetX - x
        let dy = targetY - y
        let dist = sqrt(dx * dx + dy * dy)
        
        if abs(dx) < 10.0 && abs(dy) > 10.0 {
            self.x = targetX
            let dyDirection = (dy > 0) ? 1.0 : -1.0
            self.y += (CGFloat(dyDirection) * speed)
        } else {
            if dist > 0 {
                let ratioX = dx / dist
                let ratioY = dy / dist
                self.x += (ratioX * speed)
                self.y += (ratioY * speed)
            }
            
            if abs(dx) > 5.0 {
                self.directionX = (dx > 0) ? 1.0 : -1.0
            }
        }
    }

    func eatFood(completion: @escaping () -> Void) {
        isEating = true
        isChasing = false
        
        let targetAnimation = (model.speciesId == 2) ? "Eat" : "Sit"
        setupAnimation(targetAnimation)
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            self.hunger = min(100.0, self.hunger + 35.0)
            self.isEating = false
            self.setupAnimation("Walk")
            self.saveToDatabaseInternal()
            completion()
        }
    }

    // --- DATA COORDINATION ---
    func saveToDatabase(
        name: String,
        scale: Double,
        personality: Int,
        speed: Int,
        physics: Int,
        edge: Int,
        hungerTime: Double
    ) {
        // ViewModel State update
        self.petName = name
        self.scale = scale
        self.personalityId = personality
        self.speedId = speed
        self.physicsMode = physics
        self.screenEdgeMode = edge
        
        // SwiftData Persistent Model update
        model.name = name
        model.scale = scale
        model.personalityId = personality
        model.speedId = speed
        model.physicsMode = physics
        model.screenEdgeMode = edge
        model.hungerTime = hungerTime
        
        saveToDatabaseInternal()
    }

    private func saveToDatabaseInternal() {
        try? model.modelContext?.save()
        self.objectWillChange.send()
    }

    func refreshFromModel() {
        self.petName = model.name
        self.scale = model.scale
        self.hunger = model.hunger
        self.speedId = model.speedId
        self.personalityId = model.personalityId
        self.physicsMode = model.physicsMode
        self.screenEdgeMode = model.screenEdgeMode
        
        self.objectWillChange.send()
    }

    func setupAnimation(_ name: String) {
        let matchingAnim = speciesRules?.animations.first {
            return $0.name == name
        }
        let fallback = speciesRules?.animations.first
        
        self.currentAnim = matchingAnim ?? fallback
        self.currentAnimName = name
        self.currentFrame = 1
        self.loopsRemaining = Int.random(in: 10...30)
    }

    func decideNextMood() {
        // Sleep preference when hungry
        let rollVal = Int.random(in: 0...100)
        
        if hunger < 50.0 && rollVal < 80 {
            let rollMood = Int.random(in: 0...1)
            let mood = (rollMood == 0) ? "Sleep" : "Sit"
            setupAnimation(mood)
            return
        }
        
        // Multi-weighted personality engine
        let pWeights: [Int]
        if personalityId == 1 {
            pWeights = [80, 15, 5]
        } else if personalityId == 5 {
            pWeights = [5, 15, 80]
        } else {
            pWeights = [33, 33, 34]
        }
        
        let pRoll = Int.random(in: 0...100)
        let moodIndex: Int
        
        if pRoll < pWeights[0] {
            moodIndex = 0
        } else if pRoll < (pWeights[0] + pWeights[1]) {
            moodIndex = 1
        } else {
            moodIndex = 2
        }
        
        // Execute state transition
        if moodIndex == 0 {
            setupAnimation("Sleep")
        } else if moodIndex == 1 {
            setupAnimation("Sit")
        } else {
            setupAnimation("Walk")
        }
    }

    func getSpritePath(species: SpeciesMetadata?) -> String {
        let frameSuffix = String(format: "sprite_%04d", currentFrame)
        let folder = currentAnim?.folderName ?? "dog-exotic-walk"
        let base = species?.basePath ?? "Dog"
        
        let fullPathString = "PetAssets/\(base)/\(folder)/\(frameSuffix)"
        return fullPathString
    }
    
    func toggleIsland() {
        self.isIslandActive.toggle()
        
        if isIslandActive {
            let hungerRate = 100.0 / max(1.0, model.hungerTime)
            
            let status = LivePetStatus(
                name: model.name,
                speciesId: model.speciesId,
                initialHunger: Double(Int(self.hunger)),
                hungerTimeMins: model.hungerTime,
                hungerRatePerMin: hungerRate,
                syncDate: Date(),
                iconPath: getSpritePath(species: speciesRules)
            )
            
            LiveActivityManager.shared.updateIsland(petId: self.id, status: status)
        } else {
            LiveActivityManager.shared.stopActivity()
        }
    }

    func stopChase() {
        if isChasing {
            isChasing = false
            setupAnimation("Walk")
        }
    }
    
    func teleport(to newX: CGFloat) {
        self.x = newX
    }
}
