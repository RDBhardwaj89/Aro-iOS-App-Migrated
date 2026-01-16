// 1. File name: ManagerView.swift
// 2. Date and Time: 16-Jan-2026, 05:50 PM IST
// 3. Version: 34.0
// 4. Purpose: Manager UI. FIX: Restores missing PetSelectionOverlay to scope.

import SwiftUI
import SwiftData

struct ManagerView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \PetModel.name) var myPets: [PetModel]
    @Query var speciesList: [SpeciesMetadata]
    @Query var foods: [FoodMetadata]
    @Binding var activeFood: [FoodInstance]
    var roomSize: CGSize
    @State private var selectedTab = "Pets"
    @State private var showingSelection = false
    @State private var selectedPetForEdit: PetModel?
    @Environment(\.dismiss) var dismiss

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("EN").font(.caption.bold()).padding(8).background(Color.blue.opacity(0.1)).cornerRadius(5)
                Spacer()
                Text("Aro").font(.title2.bold())
                Spacer()
                Button(action: { dismiss() }) {
                    Image(systemName: "xmark.circle.fill").foregroundColor(.gray)
                }
            }.padding()
            
            HStack(spacing: 30) {
                tabBtn("Pets")
                tabBtn("Food")
                Spacer()
            }.padding(.horizontal)
            
            Divider()
            
            if selectedTab == "Pets" {
                ScrollView {
                    LazyVGrid(columns: [GridItem(.fixed(140)), GridItem(.fixed(140))], spacing: 20) {
                        ForEach(myPets) { pet in
                            let species = speciesList.first(where: { $0.speciesId == pet.speciesId })
                            petCard(pet: pet, species: species).onTapGesture { selectedPetForEdit = pet }
                        }
                        Button(action: { showingSelection = true }) {
                            RoundedRectangle(cornerRadius: 18)
                                .stroke(Color.gray.opacity(0.2), lineWidth: 2)
                                .frame(width: 130, height: 160)
                                .overlay(Image(systemName: "plus").font(.system(size: 40)).foregroundColor(.gray))
                        }
                    }.padding(.top, 20)
                }
            } else {
                foodGrid()
            }
            
            Button(action: { dismiss() }) {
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
            SettingsView(pet: PetViewModel(model: pet, species: species), species: species)
        }
    }
    
    func foodGrid() -> some View {
        ScrollView {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 70))], spacing: 15) {
                ForEach(foods) { item in
                    Button(action: {
                        activeFood.append(FoodInstance(foodId: item.foodId, filename: item.filename, x: 150, y: 300))
                        dismiss()
                    }) {
                        if let path = Bundle.main.path(forResource: "PetAssets/\(item.filename)", ofType: nil),
                           let img = UIImage(contentsOfFile: path) {
                            Image(uiImage: img)
                                .resizable()
                                .scaledToFit()
                                .frame(width: 40)
                                .frame(width: 70, height: 70)
                                .background(Color.white)
                                .cornerRadius(10)
                                .shadow(radius: 1)
                        }
                    }
                }
            }.padding()
        }
    }
    
    func petCard(pet: PetModel, species: SpeciesMetadata?) -> some View {
        VStack {
            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: 18).fill(Color.blue.opacity(0.05)).frame(width: 130, height: 160)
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

// RESTORED: Required Selection Overlay struct
struct PetSelectionOverlay: View {
    var speciesList: [SpeciesMetadata]
    @Environment(\.modelContext) var context
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        VStack {
            Text("Add New Pet").font(.title2).bold().padding()
            ScrollView(.horizontal) {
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
                            }
                            .frame(width: 120, height: 140)
                            .background(Color.blue.opacity(0.1))
                            .cornerRadius(15)
                        }
                    }
                }.padding()
            }
            Spacer()
        }.presentationDetents([.medium])
    }
}
