import SpriteKit

final class WorldBossScene: SKScene {
    var onHudUpdate: ((Double, Double, Bool, Bool, String) -> Void)?
    
    private var hero: HeroSpec
    private var uniform: UniformSpec
    private var synergy: TeamSynergySummary
    private var store: GameStore
    
    private let playerNode = SKShapeNode(circleOfRadius: 24)
    private let bossNode = SKShapeNode(circleOfRadius: 46)
    private var moveVector = CGVector.zero
    private var bossMaxHP: Double = 5_000_000
    private var bossHP: Double = 5_000_000
    private var elapsed: Double = 0
    
    private var procRemaining: Double = 0
    private var isoProcRemaining: Double = 0
    private var accumulatedBonus: Double = 0
    private var defenseDown: Double = 0
    private var skillCooldowns: [Int: Double] = [:]
    
    init(size: CGSize, hero: HeroSpec, uniform: UniformSpec, synergy: TeamSynergySummary, store: GameStore) {
        self.hero = hero
        self.uniform = uniform
        self.synergy = synergy
        self.store = store
        let levelMult = Double(max(1, store.selectedBossLevel))
        self.bossMaxHP = 2_500_000 * levelMult
        self.bossHP = self.bossMaxHP
        super.init(size: size)
        scaleMode = .resizeFill
    }
    
    required init?(coder: NSCoder) { fatalError() }
    
    override func didMove(to view: SKView) {
        backgroundColor = UIColor(red: 0.06, green: 0.07, blue: 0.11, alpha: 1)
        
        let arena = SKShapeNode(rectOf: CGSize(width: size.width * 0.88, height: size.height * 0.65), cornerRadius: 20)
        arena.position = CGPoint(x: size.width / 2, y: size.height * 0.54)
        arena.strokeColor = .cyan.withAlphaComponent(0.35)
        arena.lineWidth = 2
        addChild(arena)
        
        playerNode.fillColor = .systemBlue
        playerNode.strokeColor = .white
        playerNode.lineWidth = 2
        playerNode.position = CGPoint(x: size.width * 0.35, y: size.height * 0.52)
        addChild(playerNode)
        
        bossNode.fillColor = .systemRed
        bossNode.strokeColor = .orange
        bossNode.lineWidth = 3
        bossNode.position = CGPoint(x: size.width * 0.68, y: size.height * 0.56)
        addChild(bossNode)
    }
    
    func setJoystick(dx: CGFloat, dy: CGFloat) {
        moveVector = CGVector(dx: dx, dy: dy)
    }
    
    func triggerSkill(id: Int) {
        guard (skillCooldowns[id] ?? 0) <= 0 else { return }
        guard let skill = uniform.skills.first(where: { $0.id == id }) else { return }
        
        skillCooldowns[id] = skill.cooldown * synergy.cooldownMult
        
        if skill.accumulateBuff > 0 {
            accumulatedBonus = min(1.2, accumulatedBonus + skill.accumulateBuff)
        }
        defenseDown = max(defenseDown, skill.defenseDown)
        
        // จำลองโอกาสติด Proc 200% และ ISO-8 พลังแห่งฮัล์ค
        if Double.random(in: 0...1) <= 0.45 { procRemaining = 5.0 }
        if Double.random(in: 0...1) <= 0.35 { isoProcRemaining = 10.0 }
        
        let hit = store.computeSkillHitDamage(
            hero: hero,
            skill: skill,
            synergy: synergy,
            isProcActive: procRemaining > 0,
            isIsoProcActive: isoProcRemaining > 0,
            accumulatedBonus: accumulatedBonus,
            enemyDefenseDown: defenseDown
        )
        
        let totalDmg = Double(hit.damage * max(1, skill.hits))
        bossHP = max(0, bossHP - totalDmg)
        
        let tag = hit.isPierce ? "PIERCE " : (hit.isCrit ? "CRIT " : "")
        let procTag = procRemaining > 0 ? " [200% PROC]" : ""
        spawnFloatingText("\(tag)\(Int(totalDmg).formatted())\(procTag)", at: bossNode.position, color: procRemaining > 0 ? .green : .yellow)
        
        let beam = SKShapeNode(rectOf: CGSize(width: 140, height: 10), cornerRadius: 5)
        beam.fillColor = skill.isIFrame ? .cyan : .orange
        beam.position = CGPoint(x: (playerNode.position.x + bossNode.position.x) / 2, y: bossNode.position.y)
        addChild(beam)
        beam.run(.sequence([.fadeOut(withDuration: 0.22), .removeFromParent()]))
        
        pushHud()
    }
    
    private func spawnFloatingText(_ text: String, at pos: CGPoint, color: UIColor) {
        let label = SKLabelNode(text: text)
        label.fontName = "Menlo-Bold"
        label.fontSize = 16
        label.fontColor = color
        label.position = CGPoint(x: pos.x + CGFloat.random(in: -30...30), y: pos.y + 45)
        addChild(label)
        label.run(.sequence([
            .group([.moveBy(x: 0, y: 48, duration: 0.65), .fadeOut(withDuration: 0.65)]),
            .removeFromParent()
        ]))
    }
    
    override func update(_ currentTime: TimeInterval) {
        let dt = 1.0 / 60.0
        elapsed += dt
        procRemaining = max(0, procRemaining - dt)
        isoProcRemaining = max(0, isoProcRemaining - dt)
        for k in skillCooldowns.keys {
            skillCooldowns[k] = max(0, (skillCooldowns[k] ?? 0) - dt)
        }
        
        let nextX = playerNode.position.x + moveVector.dx * 220 * dt
        let nextY = playerNode.position.y + moveVector.dy * 220 * dt
        playerNode.position = CGPoint(
            x: min(max(nextX, 40), size.width - 40),
            y: min(max(nextY, size.height * 0.25), size.height * 0.82)
        )
        
        if Int(elapsed * 10) % 2 == 0 {
            pushHud()
        }
    }
    
    private func pushHud() {
        let hpRatio = bossMaxHP > 0 ? bossHP / bossMaxHP : 0
        let bars = max(0, Int(ceil(hpRatio * 60)))
        onHudUpdate?(hpRatio, elapsed, procRemaining > 0, isoProcRemaining > 0, "x\(bars) HP")
    }
}
