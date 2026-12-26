import SwiftUI
import SpriteKit

struct RootTabView: View {
    @EnvironmentObject var store: GameStore
    @State private var activeSlot: Int = 1
    @State private var scene: WorldBossScene?
    @State private var bossRatio: Double = 1.0
    @State private var bossBarsText: String = "x60 HP"
    @State private var procOn: Bool = false
    @State private var isoOn: Bool = false
    @State private var joyOffset: CGSize = .zero
    
    var body: some View {
        TabView {
            battleTab
                .tabItem { Label("สู้บอส", systemImage: "flame.fill") }
            teamTab
                .tabItem { Label("จัดทีม", systemImage: "person.3.fill") }
            rosterTab
                .tabItem { Label("50 ฮีโร่", systemImage: "square.grid.2x2.fill") }
            buildTab
                .tabItem { Label("การ์ด/ISO", systemImage: "slider.horizontal.3") }
        }
    }
    
    private var currentHero: HeroSpec {
        let id = store.teamSlots[safe: activeSlot] ?? store.allHeroes.first?.id ?? "thor"
        return store.allHeroes.first(where: { $0.id == id }) ?? store.allHeroes[0]
    }
    
    private var battleTab: some View {
        ZStack {
            if let scene {
                SpriteView(scene: scene)
                    .ignoresSafeArea()
            } else {
                Color.black.ignoresSafeArea()
            }
            
            VStack {
                // แถบบอส + สถานะ Proc
                VStack(spacing: 6) {
                    HStack {
                        Text("WORLD BOSS Lv.\(store.selectedBossLevel)")
                            .font(.caption.bold())
                        Spacer()
                        Text(bossBarsText)
                            .font(.caption.monospacedDigit())
                    }
                    ProgressView(value: bossRatio)
                        .tint(.red)
                    HStack(spacing: 8) {
                        if procOn {
                            Label("200% PROC", systemImage: "bolt.fill")
                                .font(.caption2.bold())
                                .padding(.horizontal, 8).padding(.vertical, 4)
                                .background(.green.opacity(0.85), in: Capsule())
                        }
                        if isoOn {
                            Label("พลังแห่งฮัล์ค", systemImage: "sparkles")
                                .font(.caption2.bold())
                                .padding(.horizontal, 8).padding(.vertical, 4)
                                .background(.orange.opacity(0.85), in: Capsule())
                        }
                        Spacer()
                    }
                }
                .padding()
                .background(.ultraThinMaterial)
                
                Spacer()
                
                // ปุ่มสลับตัว 3 ช่อง
                HStack(spacing: 10) {
                    ForEach(0..<3, id: \.self) { idx in
                        let id = store.teamSlots[safe: idx] ?? ""
                        let h = store.allHeroes.first(where: { $0.id == id })
                        Button {
                            activeSlot = idx
                            rebuildScene()
                        } label: {
                            Text("\(idx == 0 ? "L" : idx == 1 ? "D" : "S"): \(h?.nameTH ?? "-")")
                                .font(.caption.bold())
                                .padding(.horizontal, 10).padding(.vertical, 6)
                                .background(activeSlot == idx ? Color.cyan : Color.black.opacity(0.6), in: Capsule())
                        }
                    }
                }
                .padding(.bottom, 8)
                
                // จอยซ้าย + สกิลขวา
                HStack(alignment: .bottom) {
                    Circle()
                        .fill(.white.opacity(0.18))
                        .frame(width: 105, height: 105)
                        .overlay(
                            Circle().fill(.cyan).frame(width: 42, height: 42).offset(joyOffset)
                        )
                        .gesture(
                            DragGesture()
                                .onChanged { value in
                                    let maxR: CGFloat = 32
                                    let dx = max(-maxR, min(maxR, value.translation.width))
                                    let dy = max(-maxR, min(maxR, value.translation.height))
                                    joyOffset = CGSize(width: dx, height: dy)
                                    scene?.setJoystick(dx: dx / maxR, dy: -dy / maxR)
                                }
                                .onEnded { _ in
                                    joyOffset = .zero
                                    scene?.setJoystick(dx: 0, dy: 0)
                                }
                        )
                    
                    Spacer()
                    
                    VStack(spacing: 8) {
                        HStack(spacing: 8) {
                            skillButton(id: 6, title: "T3", color: .purple)
                            skillButton(id: 5, title: "5", color: .red)
                            skillButton(id: 4, title: "4", color: .orange)
                        }
                        HStack(spacing: 8) {
                            skillButton(id: 3, title: "3c", color: .yellow)
                            skillButton(id: 2, title: "2", color: .blue)
                            skillButton(id: 1, title: "1", color: .teal)
                        }
                    }
                }
                .padding()
            }
        }
        .onAppear {
            if scene == nil { rebuildScene() }
        }
    }
    
    private func skillButton(id: Int, title: String, color: Color) -> some View {
        Button {
            scene?.triggerSkill(id: id)
        } label: {
            Text(title)
                .font(.headline.bold())
                .frame(width: 54, height: 54)
                .background(color.opacity(0.85), in: Circle())
                .foregroundStyle(.white)
        }
    }
    
    private func rebuildScene() {
        guard !store.allHeroes.isEmpty else { return }
        let hero = currentHero
        let uni = store.activeUniform(for: hero)
        let syn = store.calculateTeamSynergy(forActiveHeroIndex: activeSlot)
        let newScene = WorldBossScene(size: CGSize(width: 844, height: 390), hero: hero, uniform: uni, synergy: syn, store: store)
        newScene.onHudUpdate = { ratio, _, proc, iso, bars in
            bossRatio = ratio
            procOn = proc
            isoOn = iso
            bossBarsText = bars
        }
        scene = newScene
    }
    
    private var teamTab: some View {
        List {
            Section("ทีม 3 ตัว (0: ลีดเดอร์, 1: ตัวตีหลัก, 2: ซัพพอร์ต)") {
                ForEach(0..<3, id: \.self) { slot in
                    Picker("ช่องที่ \(slot + 1)", selection: Binding(
                        get: { store.teamSlots[safe: slot] ?? "thor" },
                        set: { store.teamSlots[slot] = $0; rebuildScene() }
                    )) {
                        ForEach(store.allHeroes) { h in
                            Text("\(h.nameTH) (\(h.nameEN))").tag(h.id)
                        }
                    }
                }
            }
            Section("สรุปบัฟซินเนอร์จี") {
                let syn = store.calculateTeamSynergy(forActiveHeroIndex: 1)
                ForEach(syn.activeSynergyNotes, id: \.self) { note in
                    Text(note).font(.footnote)
                }
                Text("Pierce: \(Int(syn.piercePercent * 100))% | ATK Mult: x\(String(format: "%.2f", syn.totalAtkMultiplier))")
                    .font(.footnote.bold())
            }
        }
    }
    
    private var rosterTab: some View {
        List(store.allHeroes) { hero in
            let uni = store.activeUniform(for: hero)
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(hero.nameTH).bold()
                    Text("• \(uni.heroClass.rawValue) / \(uni.element.rawValue)")
                        .font(.caption).foregroundStyle(.secondary)
                }
                Text(hero.leadDescTH).font(.caption)
            }
        }
    }
    
    private var buildTab: some View {
        Form {
            Section("Comic Cards") {
                Stepper("Pierce: \(Int(store.cards.piercePercent * 100))%", value: $store.cards.piercePercent, in: 0...0.25, step: 0.05)
                Stepper("All Attack: \(Int(store.cards.allAttackPercent * 100))%", value: $store.cards.allAttackPercent, in: 0...1.5, step: 0.05)
                Stepper("Boss Lv.: \(store.selectedBossLevel)", value: $store.selectedBossLevel, in: 1...99)
            }
            if !store.allHeroes.isEmpty {
                let h = currentHero
                Section("Build ของ \(h.nameTH)") {
                    Picker("ISO-8", selection: Binding(
                        get: { store.builds[h.id]?.isoSet ?? .powerOfAngryHulk },
                        set: { store.builds[h.id]?.isoSet = $0 }
                    )) {
                        ForEach(ISO8Set.allCases) { Text($0.rawValue).tag($0) }
                    }
                    Picker("CTP / Gear", selection: Binding(
                        get: { store.builds[h.id]?.customGear ?? .ctpEnergy200 },
                        set: { store.builds[h.id]?.customGear = $0 }
                    )) {
                        ForEach(CustomGearType.allCases) { Text($0.rawValue).tag($0) }
                    }
                }
            }
        }
    }
}

private extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}
