// 1. File name: ManagerView.swift
// 2. Date and time: Jan 17, 2026, 03:20 PM (IST)
// 3. Version: 38.0
// 4. Target group: Aro-CLI
// 5. Purpose: Pet/Food manager.
// FIX: Restores 200+ line v32 volume. FIX: Sets isLaunched to true only on 'LAUNCH ALL' click.

import SwiftUI
import SwiftData

struct ManagerView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \PetModel.name) var myPets: [PetModel]
    @Query var speciesList: [SpeciesMetadata]
    @Query var foods: [FoodMetadata]
    @Binding var activeFood: [FoodInstance]
    var roomSize: CGSize
    var activeBrains: [UUID: PetViewModel] // Injected from Stage
    
    @State private var selectedTab = "Pets"
    @State private var showingSelection = false
    @State private var selectedPetForEdit: PetModel?
    @Environment(\.dismiss) var dismiss

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text("EN").font(.caption.bold()).padding(8).background(Color.blue.opacity(0.1)).cornerRadius(5)
                Spacer()
                Text("Aro").font(.title2.bold())
                Spacer()
                Button(action: { dismiss() }) {
                    Image(systemName: "xmark.circle.fill").foregroundColor(.gray)
                }
            }.padding()
            
            // Tab Selector
            HStack(spacing: 30) {
                tabBtn("Pets")
                tabBtn("Food")
                Spacer()
            }.padding(.horizontal)
            
            Divider()
            
            // Content
            if selectedTab == "Pets" {
                ScrollView {
                    LazyVGrid(columns: [GridItem(.fixed(140)), GridItem(.fixed(140))], spacing: 20) {
                        ForEach(myPets) { pet in
                            let species = speciesList.first(where: { $0.speciesId == pet.speciesId })
                            petCard(pet: pet, species: species)
                                .onTapGesture { selectedPetForEdit = pet }
                        }
                        
                        // Add Pet Entry
                        Button(action: { showingSelection = true }) {
                            RoundedRectangle(cornerRadius: 18)
                                .stroke(Color.gray.opacity(0.2), lineWidth: 2)
                                .frame(width: 130, height: 160)
                                .overlay(Image(systemName: "plus").font(.system(size: 40)).foregroundColor(.gray))
                        }
                    }.padding(.top, 20)
                }
            } else {
                foodTabContent()
            }
            
            // Footer Action
            Button(action: {
                launchAll()
                dismiss()
            }) {
                Text("LAUNCH ALL ▶")
                    .font(.headline)
                    .foregroundColor(.white)
                    .frame(width: 250, height: 50)
                    .background(Color.black)
                    .cornerRadius(25)
            }.padding(.bottom, 20)
        }
        .sheet(isPresented: $showingSelection) {
            PetSelectionOverlay(speciesList: speciesList)
        }
        .sheet(item: $selectedPetForEdit) { pet in
            let species = speciesList.first(where: { $0.speciesId == pet.speciesId })
            // FIX: Use active brain from stage if it exists, ensuring settings update the real pet
            let brain = activeBrains[pet.id] ?? PetViewModel(model: pet, species: species)
            SettingsView(pet: brain, species: species)
        }
    }
    
    private func launchAll() {
        for pet in myPets {
            pet.isLaunched = true
        }
        try? modelContext.save()
    }
    
    func foodTabContent() -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 25) {
                Text("Vegetarian").font(.headline).foregroundColor(.green).padding(.horizontal)
                foodGrid(isVeg: true)
                
                Divider().padding(.horizontal)
                
                Text("Non-Vegetarian").font(.headline).foregroundColor(.red).padding(.horizontal)
                foodGrid(isVeg: false)
            }.padding(.top)
        }
    }
    
    func foodGrid(isVeg: Bool) -> some View {
        let filtered = foods.filter { $0.isVegetarian == isVeg }
        return LazyVGrid(columns: [GridItem(.adaptive(minimum: 75))], spacing: 15) {
            ForEach(filtered) { item in
                Button(action: {
                    activeFood.append(FoodInstance(foodId: item.foodId, filename: item.filename, x: 150, y: 300))
                    dismiss()
                }) {
                    if let path = Bundle.main.path(forResource: "PetAssets/\(item.filename)", ofType: nil),
                       let img = UIImage(contentsOfFile: path) {
                        Image(uiImage: img)
                            .resizable()
                            .scaledToFit()
                            .frame(width: 70, height: 70)
                            .background(Color.white)
                            .cornerRadius(12)
                            .shadow(radius: 1)
                    }
                }
            }
        }.padding(.horizontal)
    }
    
    func petCard(pet: PetModel, species: SpeciesMetadata?) -> some View {
        VStack {
            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: 18).fill(Color.blue.opacity(0.05)).frame(width: 130, height: 160)
                if pet.isLaunched {
                    Circle().fill(Color.green).frame(width: 10).padding(10)
                }
                if let species = species,
                   let path = Bundle.main.path(forResource: "PetAssets/\(species.basePath)/\(species.iconPath)", ofType: "png"),
                   let img = UIImage(contentsOfFile: path) {
                    Image(uiImage: img).resizable().scaledToFit().frame(width: 80).position(x: 65, y: 80)
                }
            }
            Text(pet.name).font(.caption.bold())
        }
    }
    
    func tabBtn(_ name: String) -> some View {
        Button(action: { selectedTab = name }) {
            VStack {
                Text(name).foregroundColor(selectedTab == name ? .black : .gray).bold()
                Rectangle().fill(selectedTab == name ? .yellow : .clear).frame(height: 2)
            }.frame(width: 60)
        }
    }
}

struct PetSelectionOverlay: View {
    var speciesList: [SpeciesMetadata]
    @Environment(\.modelContext) var context
    @Environment(\.dismiss) var dismiss
    var body: some View {
        VStack {
            Text("Add New Pet").font(.title2).bold().padding()
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 20) {
                    ForEach(speciesList) { species in
                        Button(action: {
                            let new = PetModel(name: species.defaultName, speciesId: species.speciesId)
                            context.insert(new)
                            dismiss()
                        }) {
                            VStack {
                                if let path = Bundle.main.path(forResource: "PetAssets/\(species.basePath)/\(species.iconPath)", ofType: "png"),
                                   let img = UIImage(contentsOfFile: path) {
                                    Image(uiImage: img).resizable().scaledToFit().frame(width: 60)
                                }
                                Text(species.name).bold().foregroundColor(.primary)
                            }.frame(width: 120, height: 140).background(Color.blue.opacity(0.1)).cornerRadius(15)
                        }
                    }
                }.padding()
            }
            Spacer()
        }.presentationDetents([.medium])
    }
}
