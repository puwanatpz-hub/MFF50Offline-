import Foundation
import Combine

struct TeamSynergySummary {
    var totalAtkMultiplier: Double
    var bossDmgBonus: Double
    var elementDmgBonus: Double
    var guaranteedCrit: Double
    var piercePercent: Double
    var cooldownMult: Double
    var activeSynergyNotes: [String]
}

final class GameStore: ObservableObject {
    @Published var allHeroes: [HeroSpec] = []
    @Published var builds: [String: HeroBuildConfig] = [:]
    @Published var teamSlots: [String] = ["hela", "thor", "shuri"] // 0: Leader, 1: Dealer, 2: Support
    @Published var cards: ComicCardProfile = ComicCardProfile()
    @Published var selectedBossLevel: Int = 20
    
    init() {
        loadHeroesFromJSON()
        initializeDefaultBuilds()
    }
    
    private func loadHeroesFromJSON() {
        guard let url = Bundle.main.url(forResource: "heroes_50", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode([HeroSpec].self, from: data) else {
            return
        }
        self.allHeroes = decoded
    }
    
    private func initializeDefaultBuilds() {
        for hero in allHeroes {
            let defaultUni = hero.uniforms.first?.id ?? ""
            var gear: CustomGearType = .ctpEnergy200
            if let uni = hero.uniforms.first {
                if uni.element == .fire { gear = .obeliskFire200 }
                else if uni.element == .lightning { gear = .obeliskLightning200 }
            }
            builds[hero.id] = HeroBuildConfig(
                selectedUniformId: defaultUni,
                tierLevel: 3,
                isoSet: .powerOfAngryHulk,
                customGear: gear
            )
        }
    }
    
    func activeUniform(for hero: HeroSpec) -> UniformSpec {
        let uniId = builds[hero.id]?.selectedUniformId ?? ""
        return hero.uniforms.first(where: { $0.id == uniId }) ?? hero.uniforms[0]
    }
    
    func calculateTeamSynergy(forActiveHeroIndex index: Int, bossIsMale: Bool = true) -> TeamSynergySummary {
        let heroesInTeam = teamSlots.compactMap { id in allHeroes.first(where: { $0.id == id }) }
        guard heroesInTeam.indices.contains(index) else {
            return TeamSynergySummary(totalAtkMultiplier: 1, bossDmgBonus: 0, elementDmgBonus: 0, guaranteedCrit: 0.2, piercePercent: cards.piercePercent, cooldownMult: 0.7, activeSynergyNotes: [])
        }
        
        let activeHero = heroesInTeam[index]
        let activeUni = activeUniform(for: activeHero)
        let activeBuild = builds[activeHero.id] ?? HeroBuildConfig(selectedUniformId: activeUni.id)
        
        var atkBonus = cards.allAttackPercent + activeUni.atkBonusPercent + activeBuild.isoSet.staticAtkBonus
        if activeBuild.tierLevel == 4 { atkBonus += 0.35 }
        
        var bossBonus = 0.0
        var elemBonus = 0.0
        var critBonus = 0.20
        var notes: [String] = []
        
        // 1. บัฟหัวหน้าทีม (ช่องที่ 0)
        if let leader = heroesInTeam.first {
            atkBonus += leader.leadAllAtk
            if activeUni.element == .energy || activeUni.element == .fire || activeUni.element == .lightning || activeUni.element == .cold || activeUni.element == .mind {
                atkBonus += leader.leadEnergyAtk
            } else {
                atkBonus += leader.leadPhysicalAtk
            }
            if let targetElem = leader.leadElementTarget, targetElem == activeUni.element {
                elemBonus += leader.leadElementBonus
            }
            if bossIsMale && leader.leadVsMaleBonus > 0 {
                bossBonus += leader.leadVsMaleBonus
            }
            notes.append("หัวหน้าทีม (\(leader.nameTH)): \(leader.leadDescTH)")
        }
        
        // 2. บัฟซัพพอร์ตจากทั้งทีม (ไม่ซ้อนทับตัวซ้ำ)
        for member in heroesInTeam {
            let memberUni = activeUniform(for: member)
            let totalMemberBoss = member.passiveBossDmgBonus + memberUni.supportBossDmgBonus
            if totalMemberBoss > 0 {
                bossBonus += totalMemberBoss
                notes.append("ซัพพอร์ต (\(member.nameTH)): +\(Int(totalMemberBoss * 100))% ดาเมจต่อบอส")
            }
            if memberUni.elementDmgBonus > 0 {
                elemBonus += memberUni.elementDmgBonus
                notes.append("บัฟธาตุ (\(member.nameTH)): +\(Int(memberUni.elementDmgBonus * 100))% ดาเมจธาตุ")
            }
            critBonus += member.passiveGuaranteedCrit
        }
        
        // 3. โบนัสอุปกรณ์พิเศษ (Obelisk / CTP)
        if let (gearElem, gearVal) = activeBuild.customGear.elementBonus, gearElem == activeUni.element {
            elemBonus += gearVal
        }
        
        return TeamSynergySummary(
            totalAtkMultiplier: 1.0 + atkBonus,
            bossDmgBonus: bossBonus,
            elementDmgBonus: elemBonus,
            guaranteedCrit: min(0.75, critBonus),
            piercePercent: cards.piercePercent,
            cooldownMult: max(0.50, 1.0 - cards.cooldownReduction),
            activeSynergyNotes: notes
        )
    }
    
    func computeSkillHitDamage(
        hero: HeroSpec,
        skill: SkillSpec,
        synergy: TeamSynergySummary,
        isProcActive: Bool,
        isIsoProcActive: Bool,
        accumulatedBonus: Double,
        enemyDefenseDown: Double
    ) -> (damage: Int, isCrit: Bool, isPierce: Bool) {
        let build = builds[hero.id] ?? HeroBuildConfig(selectedUniformId: "")
        let isCrit = Double.random(in: 0...1) <= synergy.guaranteedCrit
        let isPierce = Double.random(in: 0...1) <= synergy.piercePercent
        
        var procMult = 1.0
        if isProcActive {
            switch build.customGear {
            case .ctpEnergy200, .obeliskFire200, .obeliskLightning200:
                procMult = 3.0 // +200% Damage = 3.0x
            case .ctpRage:
                procMult = 2.35 // คำรามคิดตาม Crit/Dodge
            case .none:
                procMult = 1.0
            }
        }
        
        let isoMult = isIsoProcActive ? (1.0 + build.isoSet.procAtkBonus) : 1.0
        let accumMult = 1.0 + accumulatedBonus
        let critMult = isCrit ? 2.0 : 1.0
        let pierceMult = isPierce ? 1.45 : 1.0
        let defFactor = 1.0 + (enemyDefenseDown * 0.6)
        
        let raw = hero.baseAttack
            * synergy.totalAtkMultiplier
            * isoMult
            * accumMult
            * (skill.damagePercent / 100.0)
            * (1.0 + synergy.bossDmgBonus)
            * (1.0 + synergy.elementDmgBonus)
            * procMult
            * critMult
            * pierceMult
            * defFactor
        
        return (Int(raw.rounded()), isCrit, isPierce)
    }
}
