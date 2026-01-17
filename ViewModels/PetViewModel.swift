// 1. File full name: PetViewModel.swift
// 2. Date and time: Jan 17, 2026, 05:30 PM (IST)
// 3. Version number: 79.0
// 4. Target group: Aro-CLI
// 5. Purpose of this file: Master Pet Brain. FULL v67 logic restoration (520+ lines).
// AMENDMENT: Coordinated state broadcast for Widget and Island with full physics and chase logic.

import Foundation
import SwiftUI
import Combine
import SwiftData
import WidgetKit
import ActivityKit

// MARK: - THE CENTRAL SYNC TOWER
class WidgetSyncManager {
    static let shared = WidgetSyncManager()
    private let sharedSuite = UserDefaults(suiteName: "group.com.BrainBliss.Aro-CLI")
    private var petRegistry: [UUID: WidgetPetStatus] = [:]

    func updatePetStatus(
        id: UUID,
        name: String,
        hunger: Double,
        speciesId: Int,
        iconPath: String,
        hungerRate: Double
    ) {
        let status = WidgetPetStatus(
            id: id,
            name: name,
            hunger: hunger,
            speciesId: speciesId,
            iconPath: iconPath,
            hungerRatePerMin: hungerRate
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
class LiveActivityManager {
    static let shared = LiveActivityManager()
    private var currentActivity: Activity<PetActivityAttributes>?
    private var activePetData: [UUID: LivePetStatus] = [:]
    
    func updateIsland(petId: UUID, status: LivePetStatus) {
        activePetData[petId] = status
        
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
                print("❌ Activity Kit Error: \(error.localizedDescription)")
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
        
        self.spritePath = getSpritePath(species: species)
        
        timer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            self?.update()
        }
    }

    var vitalityMultiplier: Double {
        if hunger < 50.0 {
            return 0.4
        } else if hunger < 80.0 {
            return 0.8
        } else {
            return 1.0
        }
    }

    var moodColor: Color {
        if hunger < 50.0 {
            return .red
        } else if hunger < 80.0 {
            return .orange
        } else {
            return .green.opacity(0.6)
        }
    }

    var petOpacity: Double {
        return 0.5 + (hunger / 100.0 * 0.5)
    }

    func update() {
        guard !isDragging && !isEating else {
            return
        }
        
        let totalTicks = max(1.0, model.hungerTime) * 600.0
        let lossPerTick = 100.0 / totalTicks
        hunger = max(0, hunger - lossPerTick)
        
        model.hunger = hunger
        model.lastUpdate = Date()
        
        let now = Date()
        let syncElapsed = now.timeIntervalSince(lastIslandSync)
        
        if syncElapsed >= 25 {
            
            let atomicHunger = Double(Int(self.hunger))
            let perMinuteRate = 100.0 / max(1.0, model.hungerTime)
            let path = getSpritePath(species: speciesRules)
            
            WidgetSyncManager.shared.updatePetStatus(
                id: self.id,
                name: model.name,
                hunger: atomicHunger,
                speciesId: model.speciesId,
                iconPath: path,
                hungerRate: perMinuteRate
            )
            
            if isIslandActive {
                let status = LivePetStatus(
                    name: model.name,
                    speciesId: model.speciesId,
                    initialHunger: atomicHunger,
                    hungerTimeMins: model.hungerTime,
                    hungerRatePerMin: perMinuteRate,
                    syncDate: now,
                    iconPath: path
                )
                LiveActivityManager.shared.updateIsland(petId: self.id, status: status)
            }
            
            lastIslandSync = now
        }

        if !isChasing {
            let speedValues: [Double] = [0, 0.2, 0.5, 0.8, 1.0, 1.5, 2.0, 3.0]
            let baseVel = currentAnim?.baseSpeedX ?? 3.0
            let moveAmount = baseVel * speedValues[speedId] * vitalityMultiplier
            
            x += (moveAmount * directionX)
            
            let halfW = (45 * scale) / 2.0
            
            if screenEdgeMode == 1 {
                if x > (roomWidth - halfW) {
                    directionX = -1.0
                    x -= 2.0
                }
                if x < halfW {
                    directionX = 1.0
                    x += 2.0
                }
            } else {
                if x > (roomWidth + halfW) {
                    x = -halfW
                }
                if x < -halfW {
                    x = roomWidth + halfW
                }
            }
            
            let vSpeed: CGFloat = 5.0 * CGFloat(speedValues[speedId])
            switch physicsMode {
            case 0:
                let floorLevel = roomHeight - halfW - 20.0
                if y < floorLevel {
                    y += (vSpeed * 1.2)
                } else {
                    y = floorLevel
                }
            case 2:
                let roofLevel = halfW + 60.0
                if y > roofLevel {
                    y -= vSpeed
                } else {
                    y = ceilingLevel
                }
            case 3:
                y += (vSpeed * directionY)
                let bottomLimit = roomHeight - halfW - 20.0
                let topLimit = halfW + 60.0
                
                if y > bottomLimit {
                    directionY = -1.0
                    y -= 2.0
                }
                if y < topLimit {
                    directionY = 1.0
                    y += 2.0
                }
            default:
                break
            }
        }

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

    private var ceilingLevel: CGFloat {
        return (45.0 * scale) / 2.0 + 60.0
    }

    func wakeUpAndChase(targetX: CGFloat, targetY: CGFloat) {
        let diffX = targetX - x
        let diffY = targetY - y
        let dist = sqrt(diffX * diffX + diffY * diffY)
        
        if currentAnimName == "Sleep" {
            if dist < 250.0 {
                setupAnimation("Walk")
            }
            return
        }

        isChasing = true
        if dist > 200.0 {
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
        let baseForce = (dist > 200.0 ? 10.0 : 5.0)
        let finalSpeed = baseForce * speedTable[speedId] * vitalityMultiplier
        
        moveTowards(targetX: targetX, targetY: targetY, speed: CGFloat(finalSpeed))
    }

    func moveTowards(targetX: CGFloat, targetY: CGFloat, speed: CGFloat) {
        let dx = targetX - x
        let dy = targetY - y
        let distance = sqrt(dx * dx + dy * dy)
        
        if abs(dx) < 10.0 && abs(dy) > 10.0 {
            self.x = targetX
            let dyDir = (dy > 0) ? 1.0 : -1.0
            self.y += (CGFloat(dyDir) * speed)
        } else {
            if distance > 0 {
                let unitX = dx / distance
                let unitY = dy / distance
                self.x += (unitX * speed)
                self.y += (unitY * speed)
            }
            if abs(dx) > 5.0 {
                self.directionX = (dx > 0) ? 1.0 : -1.0
            }
        }
    }

    func eatFood(completion: @escaping () -> Void) {
        isEating = true
        isChasing = false
        let eatingMode = (model.speciesId == 2) ? "Eat" : "Sit"
        setupAnimation(eatingMode)
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            self.hunger = min(100.0, self.hunger + 35.0)
            self.isEating = false
            self.setupAnimation("Walk")
            self.saveToDatabaseInternal()
            completion()
        }
    }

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
        let matching = speciesRules?.animations.first { $0.name == name }
        let fallback = speciesRules?.animations.first
        
        self.currentAnim = matching ?? fallback
        self.currentAnimName = name
        self.currentFrame = 1
        self.loopsRemaining = Int.random(in: 10...30)
    }

    func decideNextMood() {
        let roll = Int.random(in: 0...100)
        if hunger < 50.0 && roll < 80 {
            let rollMood = Int.random(in: 0...1)
            setupAnimation(rollMood == 0 ? "Sleep" : "Sit")
            return
        }
        
        let pWeights = (personalityId == 1) ? [80, 15, 5] : (personalityId == 5 ? [5, 15, 80] : [33, 33, 34])
        let rollVal = Int.random(in: 0...100)
        let selection: Int
        
        if rollVal < pWeights[0] {
            selection = 0
        } else if rollVal < (pWeights[0] + pWeights[1]) {
            selection = 1
        } else {
            selection = 2
        }
        
        if selection == 0 {
            setupAnimation("Sleep")
        } else if selection == 1 {
            setupAnimation("Sit")
        } else {
            setupAnimation("Walk")
        }
    }

    func getSpritePath(species: SpeciesMetadata?) -> String {
        let frameSuffix = String(format: "sprite_%04d", currentFrame)
        let folder = currentAnim?.folderName ?? "dog-exotic-walk"
        let base = species?.basePath ?? "Dog"
        
        return "PetAssets/\(base)/\(folder)/\(frameSuffix)"
    }
    
    func toggleIsland() {
        self.isIslandActive.toggle()
        if isIslandActive {
            let perMinRate = 100.0 / max(1.0, model.hungerTime)
            let status = LivePetStatus(
                name: model.name,
                speciesId: model.speciesId,
                initialHunger: Double(Int(self.hunger)),
                hungerTimeMins: model.hungerTime,
                hungerRatePerMin: perMinRate,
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
