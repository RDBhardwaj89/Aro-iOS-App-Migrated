// 1. File full name: PetViewModel.swift
// 2. Date and time: Jan 17, 2026, 04:25 PM (IST)
// 3. Version number: 74.0
// 4. Target group: Aro-CLI
// 5. Purpose of this file: Master Pet Brain. Full v67 logic restoration. Coordinates multi-pet Island sync.
// FIX: Implements Atomic Hunger Snapshotting to ensure the Widget and Island always show identical percentages.

import Foundation
import SwiftUI
import Combine
import SwiftData
import WidgetKit
import ActivityKit

// MARK: - THE CENTRAL SYNC TOWER
// Handles the JSON registry for Home Screen Widgets
class WidgetSyncManager {
    static let shared = WidgetSyncManager()
    private let sharedSuite = UserDefaults(suiteName: "group.com.BrainBliss.Aro-CLI")
    private var petRegistry: [UUID: WidgetPetStatus] = [:]

    func updatePetStatus(id: UUID, name: String, hunger: Double, speciesId: Int, iconPath: String) {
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
            WidgetCenter.shared.reloadAllTimelines()
        }
    }
}

// MARK: - THE LIVE ACTIVITY MANAGER
// Aggregates status from all active view models into a single Island session
class LiveActivityManager {
    static let shared = LiveActivityManager()
    private var currentActivity: Activity<PetActivityAttributes>?
    private var activePetData: [UUID: LivePetStatus] = [:]
    
    func updateIsland(petId: UUID, status: LivePetStatus) {
        // Update the global registry
        activePetData[petId] = status
        
        // Sort pets by name for consistent UI ordering
        let allLivePets = Array(activePetData.values).sorted(by: { p1, p2 in
            return p1.name < p2.name
        })
        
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
    
    @Published var x: CGFloat = CGFloat.random(in: 100...250)
    @Published var y: CGFloat = CGFloat.random(in: 200...400)
    @Published var directionX: CGFloat = 1
    @Published var directionY: CGFloat = 1
    @Published var currentFrame: Int = 1
    @Published var spritePath: String = ""
    @Published var currentAnimName: String = "Walk"
    
    @Published var isDragging: Bool = false
    @Published var isEating: Bool = false
    @Published var isChasing: Bool = false
    @Published var isIslandActive: Bool = false

    @Published var scale: Double = 1.0
    @Published var hunger: Double = 100.0
    @Published var speedId: Int = 4
    @Published var personalityId: Int = 3
    @Published var physicsMode: Int = 0
    @Published var screenEdgeMode: Int = 1
    @Published var petName: String = ""
    
    var currentAnim: AnimationMetadata?
    private var loopsRemaining: Int = 10
    private var timer: Timer?
    private var lastIslandSync: Date = Date.distantPast
    
    var roomWidth: CGFloat = 350
    var roomHeight: CGFloat = 600

    init(model: PetModel, species: SpeciesMetadata?) {
        self.id = model.id
        self.model = model
        self.speciesRules = species
        
        refreshFromModel()
        
        setupAnimation(species?.startAnimation ?? "Walk")
        
        // Populate spritePath for initial display
        self.spritePath = getSpritePath(species: species)
        
        timer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            self?.update()
        }
    }

    // --- VITALITY MULTIPLIERS ---
    var vitalityMultiplier: Double {
        if hunger < 50 {
            return 0.4
        } else if hunger < 80 {
            return 0.8
        } else {
            return 1.0
        }
    }

    var moodColor: Color {
        if hunger < 50 {
            return .red
        } else if hunger < 80 {
            return .orange
        } else {
            return .green.opacity(0.6)
        }
    }

    var petOpacity: Double {
        return 0.5 + (hunger / 100.0 * 0.5)
    }

    // --- CORE ENGINE LOOP ---
    func update() {
        guard !isDragging && !isEating else {
            return
        }
        
        let totalTicks = max(1.0, model.hungerTime) * 600.0
        hunger = max(0, hunger - (100.0 / totalTicks))
        
        // Persist to SwiftData model periodically
        model.hunger = hunger
        model.lastUpdate = Date()
        
        // --- FIXED ATOMIC SYNC BLOCK (POINT 3) ---
        if isIslandActive && Date().timeIntervalSince(lastIslandSync) >= 30 {
            
            // 1. Take a unified snapshot to prevent rounding drift between targets
            let atomicSyncValue = Double(Int(self.hunger))
            let path = getSpritePath(species: speciesRules)
            
            // 2. Broadcast to Widget
            WidgetSyncManager.shared.updatePetStatus(
                id: self.id,
                name: model.name,
                hunger: atomicSyncValue,
                speciesId: model.speciesId,
                iconPath: path
            )
            
            // 3. Broadcast to Island Manager
            let currentStatus = LivePetStatus(
                name: model.name,
                speciesId: model.speciesId,
                initialHunger: atomicSyncValue,
                hungerTimeMins: model.hungerTime,
                syncDate: Date(),
                iconPath: path
            )
            LiveActivityManager.shared.updateIsland(petId: self.id, status: currentStatus)
            
            lastIslandSync = Date()
        }

        // --- FULL PHYSICS ENGINE ---
        if !isChasing {
            let speedValues: [Double] = [0, 0.2, 0.5, 0.8, 1.0, 1.5, 2.0, 3.0]
            let baseVelocity = currentAnim?.baseSpeedX ?? 3.0
            let moveSpeed = baseVelocity * speedValues[speedId] * vitalityMultiplier
            
            x += (moveSpeed * directionX)
            
            let halfW = (45 * scale) / 2
            
            // Horizontal Persistence Logic (Bounce/Wrap)
            if screenEdgeMode == 1 {
                if x > (roomWidth - halfW) {
                    directionX = -1
                    x -= 2
                }
                if x < halfW {
                    directionX = 1
                    x += 2
                }
            } else {
                if x > roomWidth + halfW {
                    x = -halfW
                }
                if x < -halfW {
                    x = roomWidth + halfW
                }
            }
            
            // Vertical Physics Logic (Switch Restoration)
            let vSpeed: CGFloat = 5.0 * speedValues[speedId]
            switch physicsMode {
            case 0: // Floor
                let groundLevel = roomHeight - halfW - 20
                if y < groundLevel {
                    y += vSpeed * 1.2
                } else {
                    y = groundLevel
                }
            case 2: // Float
                let roofLevel = halfW + 60
                if y > roofLevel {
                    y -= vSpeed
                } else {
                    y = roofLevel
                }
            case 3: // Bounce
                y += (vSpeed * directionY)
                if y > (roomHeight - halfW - 20) {
                    directionY = -1
                    y -= 2
                }
                if y < (halfW + 60) {
                    directionY = 1
                    y += 2
                }
            default:
                break // Case 1: Free
            }
        }

        // --- ANIMATION FRAME ENGINE ---
        currentFrame += 1
        let frameLimit = currentAnim?.frameCount ?? 1
        if currentFrame > frameLimit {
            currentFrame = 1
            if !isChasing {
                loopsRemaining -= 1
                if loopsRemaining <= 0 {
                    decideNextMood()
                }
            }
        }
        
        self.spritePath = getSpritePath(species: speciesRules)
    }

    // --- C# PORTED CHASE LOGIC ---
    func wakeUpAndChase(targetX: CGFloat, targetY: CGFloat) {
        let dx = targetX - x
        let dy = targetY - y
        let dist = sqrt(dx * dx + dy * dy)
        
        if currentAnimName == "Sleep" {
            if dist < 250 {
                setupAnimation("Walk")
            }
            return
        }

        isChasing = true
        if dist > 200 {
            if currentAnimName != "Run" && currentAnimName != "Fly" {
                let chaseAnim = (model.speciesId == 2) ? "Fly" : "Run"
                setupAnimation(chaseAnim)
            }
        } else {
            if currentAnimName != "Walk" {
                setupAnimation("Walk")
            }
        }

        let speedTable: [Double] = [0, 0.2, 0.5, 0.8, 1.0, 1.5, 2.0, 3.0]
        let moveForce = (dist > 200 ? 10.0 : 5.0)
        let speed = moveForce * speedTable[speedId] * vitalityMultiplier
        
        moveTowards(targetX: targetX, targetY: targetY, speed: speed)
    }

    func moveTowards(targetX: CGFloat, targetY: CGFloat, speed: CGFloat) {
        let dx = targetX - x
        let dy = targetY - y
        let dist = sqrt(dx * dx + dy * dy)
        
        if abs(dx) < 10 && abs(dy) > 10 {
            self.x = targetX
            let stepY = (dy > 0 ? 1 : -1) * speed
            self.y += stepY
        } else {
            if dist > 0 {
                let stepX = (dx / dist) * speed
                let stepY = (dy / dist) * speed
                self.x += stepX
                self.y += stepY
            }
            if abs(dx) > 5 {
                self.directionX = (dx > 0) ? 1 : -1
            }
        }
    }

    func eatFood(completion: @escaping () -> Void) {
        isEating = true
        isChasing = false
        let eatAnim = (model.speciesId == 2) ? "Eat" : "Sit"
        setupAnimation(eatAnim)
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            self.hunger = min(100, self.hunger + 35)
            self.isEating = false
            self.setupAnimation("Walk")
            self.saveToDatabaseInternal()
            completion()
        }
    }

    // --- COORDINATED PERSISTENCE ---
    func saveToDatabase(name: String, scale: Double, personality: Int, speed: Int, physics: Int, edge: Int, hungerTime: Double) {
        self.petName = name
        self.scale = scale
        self.personalityId = personality
        self.speedId = speed
        self.physicsMode = physics
        self.screenEdgeMode = edge
        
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
        let anim = speciesRules?.animations.first(where: { $0.name == name }) ?? speciesRules?.animations.first
        self.currentAnim = anim
        self.currentAnimName = name
        self.currentFrame = 1
        self.loopsRemaining = Int.random(in: 10...30)
    }

    func decideNextMood() {
        if hunger < 50 && Int.random(in: 0...100) < 80 {
            let mood = (Int.random(in: 0...1) == 0) ? "Sleep" : "Sit"
            setupAnimation(mood)
            return
        }
        
        let pWeights = (personalityId == 1) ? [80, 15, 5] : (personalityId == 5 ? [5, 15, 80] : [33, 33, 34])
        let roll = Int.random(in: 0...100)
        let targetMood: Int
        
        if roll < pWeights[0] {
            targetMood = 0
        } else if roll < (pWeights[0] + pWeights[1]) {
            targetMood = 1
        } else {
            targetMood = 2
        }
        
        if targetMood == 0 {
            setupAnimation("Sleep")
        } else if targetMood == 1 {
            setupAnimation("Sit")
        } else {
            setupAnimation("Walk")
        }
    }

    func getSpritePath(species: SpeciesMetadata?) -> String {
        let frameString = String(format: "sprite_%04d", currentFrame)
        let folder = currentAnim?.folderName ?? "dog-exotic-walk"
        let base = species?.basePath ?? "Dog"
        return "PetAssets/\(base)/\(folder)/\(frameString)"
    }
    
    func toggleIsland() {
        self.isIslandActive.toggle()
        if isIslandActive {
            let status = LivePetStatus(
                name: model.name,
                speciesId: model.speciesId,
                initialHunger: Double(Int(self.hunger)),
                hungerTimeMins: model.hungerTime,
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
}
