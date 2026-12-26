import Foundation

enum HeroClass: String, Codable, CaseIterable {
    case blast = "Blast"
    case universal = "Universal"
    case combat = "Combat"
    case speed = "Speed"
}

enum ElementType: String, Codable {
    case physical = "Physical"
    case energy = "Energy"
    case fire = "Fire"
    case lightning = "Lightning"
    case cold = "Cold"
    case poison = "Poison"
    case mind = "Mind"
}

enum HeroRole: String, Codable {
    case leader = "Leader"
    case dealer = "Dealer"
    case support = "Support"
}

struct SkillSpec: Codable, Identifiable {
    let id: Int              // 1..5, 6 = T3/Awakened
    let name: String
    let cooldown: Double
    let damagePercent: Double
    let hits: Int
    let isIFrame: Bool
    let isCancelable: Bool   // กด Cancel ซ้อนสกิลได้ไหม (เช่น 3c -> 4c -> 5)
    let defenseDown: Double  // All Defense Down สูงสุด เช่น 0.50
    let accumulateBuff: Double // สะสมดาเมจเพิ่ม ATK เช่น 0.45
}

struct UniformSpec: Codable, Identifiable {
    let id: String
    let name: String
    let heroClass: HeroClass
    let element: ElementType
    let atkBonusPercent: Double
    let supportBossDmgBonus: Double // บัฟให้ทีมตีบอส/วายร้ายแรงขึ้น
    let elementDmgBonus: Double     // บัฟธาตุให้ทีม (เช่น ซันสปอต / แอนเชียนวัน)
    let skills: [SkillSpec]
}

struct HeroSpec: Codable, Identifiable {
    let id: String
    let nameTH: String
    let nameEN: String
    let role: HeroRole
    let isVillain: Bool
    let isMale: Bool
    let baseAttack: Double
    let baseHP: Double
    let leadDescTH: String
    let leadAllAtk: Double
    let leadEnergyAtk: Double
    let leadPhysicalAtk: Double
    let leadElementBonus: Double
    let leadElementTarget: ElementType?
    let leadVsMaleBonus: Double
    let passiveBossDmgBonus: Double
    let passiveGuaranteedCrit: Double
    let uniforms: [UniformSpec]
}

// MARK: - Build & Gear (ISO-8 / CTP / Cards)
enum ISO8Set: String, Codable, CaseIterable, Identifiable {
    case powerOfAngryHulk = "พลังแห่งฮัล์ค (POAH)"
    case overdrive = "โอเวอร์ไดรฟ์ (Overdrive)"
    case hawksEye = "ฮอว์กอาย (Hawk's Eye)"
    case none = "ยังไม่ใส่เซ็ต"
    
    var id: String { rawValue }
    
    var staticAtkBonus: Double {
        self == .none ? 0.0 : 0.085
    }
    
    var procAtkBonus: Double {
        self == .none ? 0.0 : 0.40 // +40% All Attack เมื่อติด Proc
    }
}

enum CustomGearType: String, Codable, CaseIterable, Identifiable {
    case ctpEnergy200 = "CTP of Energy (Proc 200%)"
    case ctpRage = "CTP of Rage (คำราม 0.9%)"
    case obeliskFire200 = "Obelisk ไฟ + Proc 200%"
    case obeliskLightning200 = "Obelisk สายฟ้า + Proc 200%"
    case none = "ยังไม่ใส่อุปกรณ์พิเศษ"
    
    var id: String { rawValue }
    
    var elementBonus: (ElementType, Double)? {
        switch self {
        case .obeliskFire200: return (.fire, 0.40)
        case .obeliskLightning200: return (.lightning, 0.40)
        default: return nil
        }
    }
}

struct HeroBuildConfig: Codable {
    var selectedUniformId: String
    var tierLevel: Int = 3          // 3 = T3 Lv.70, 4 = T4 Lv.80
    var isoSet: ISO8Set = .powerOfAngryHulk
    var customGear: CustomGearType = .ctpEnergy200
}

struct ComicCardProfile: Codable {
    var allAttackPercent: Double = 0.65      // +65% All Attack จากการ์ด
    var ignoreDefensePercent: Double = 0.35  // +35% Ignore Defense
    var cooldownReduction: Double = 0.32     // ลดคูลดาวน์ 32%
    var piercePercent: Double = 0.10         // เจาะเกราะพิเศษ 10% (Blue Stars)
}
