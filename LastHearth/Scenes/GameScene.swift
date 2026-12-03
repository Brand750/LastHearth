//
//  GameScene.swift
//  LastHearth
//
//  Created by on 08/09/26.
//

import SpriteKit
import GameplayKit

/// Thin orchestrator: finds the nodes placed in the Scene Editor, builds
/// the gameplay systems, wires their callbacks together, forwards touches,
/// and steps enemy agents every frame. Gameplay logic itself lives in the
/// dedicated controllers/nodes, not here.
class GameScene: SKScene {

    private var houseNode: SKSpriteNode?
    private var spawnZones: [SKNode] = []
    private var shooterNode: SKSpriteNode?

    private var aim: AimController!
    private var weapon: WeaponController!
    private var effects: EffectsController!
    private var hud: HUDController?
    private var waveManager: WaveManager!
    private var house: HouseController!
    private var perfectShot: PerfectShotController!
    private var gameOver: GameOverController!
    private let score = ScoreController()

    private var houseAgent: GKAgent2D?
    private var activeEnemies: [EnemyNode] = []
    private var lastUpdateTime: TimeInterval = 0

    /// Every enemy is a child of this one node, which exists so slow motion
    /// can be applied to all of them — including corpses already mid-death
    /// animation — by setting a single `speed` value. Tracking per-enemy
    /// speed instead would leave any enemy that died during the slow-motion
    /// moment permanently animating at a quarter rate, since it's no longer
    /// in `activeEnemies` to be restored.
    private let enemyLayer = SKNode()

    /// Multiplies the delta time fed to enemy agents. 1.0 normally,
    /// `PerfectShotController.slowFactor` during a perfect shot. This is the
    /// only place slow motion touches steering; `enemyLayer.speed` covers
    /// the animation side.
    private var timeScale: CGFloat = 1.0

    /// False once the run has ended, which stops firing, wave progression,
    /// and house damage from doing anything further.
    private var isRunActive = true

    private var sceneRect: CGRect {
        CGRect(x: -size.width * anchorPoint.x,
               y: -size.height * anchorPoint.y,
               width: size.width,
               height: size.height)
    }

    /// Single place the battle scene is loaded from, used by both the
    /// tutorial handoff and the results-screen restart so the scale mode and
    /// failure handling can't drift between the two paths.
    static func makeFromFile() -> GameScene? {
        guard let scene = SKScene(fileNamed: "GameScene") as? GameScene else { return nil }
        scene.scaleMode = .aspectFill
        return scene
    }

    override func didMove(to view: SKView) {
        houseNode = childNode(withName: "houseNode") as? SKSpriteNode
        shooterNode = childNode(withName: "shooterNode") as? SKSpriteNode
        enumerateChildNodes(withName: "spawnZone*") { node, _ in
            // These are editor markers, not art — only their positions matter.
            // Hidden here rather than deleted from the .sks so they stay
            // visible and draggable in the Scene Editor, and hidden rather
            // than alpha-zeroed so SpriteKit skips them entirely at draw time.
            node.isHidden = true
            self.spawnZones.append(node)
        }

        enemyLayer.zPosition = 30
        addChild(enemyLayer)

        setUpCamera()
        setUpHUD()
        setUpHouseAgent()
        setUpHouse()
        setUpScoring()

        let muzzleOrigin = computeMuzzleOrigin()
        let playableBounds = computePlayableBounds()

        aim = AimController(scene: self, muzzleOrigin: muzzleOrigin, playableBounds: playableBounds)
        effects = EffectsController(scene: self, camera: camera!)

        perfectShot = PerfectShotController(camera: camera)
        addChild(perfectShot)
        perfectShot.onTimeScaleChanged = { [weak self] scale in
            self?.applyTimeScale(scale)
        }

        gameOver = GameOverController(camera: camera, screenSize: size)
        gameOver.onRestart = { [weak self] in self?.restartRun() }
        gameOver.onMainMenu = { [weak self] in self?.returnToIntro() }

        weapon = WeaponController()
        addChild(weapon)
        wireWeaponCallbacks()

        hud?.setupAmmoPips(magSize: weapon.magSize)

        setUpWaveManager()
        verifySceneSetup()

        // Switches off the intro track that's been playing since the title
        // screen. Safe to call on a restart too — AudioController no-ops when
        // the requested track is already the one playing, so the battle music
        // doesn't restart from the top.
        AudioController.shared.playMusic(.battle)
    }

    override func update(_ currentTime: TimeInterval) {
        let rawDelta = lastUpdateTime == 0 ? 0 : currentTime - lastUpdateTime
        lastUpdateTime = currentTime

        guard isRunActive else { return }

        let deltaTime = rawDelta * Double(timeScale)
        for enemy in activeEnemies {
            enemy.agent.update(deltaTime: deltaTime)
        }
        resolveEnemiesReachingHouse()
    }

    // MARK: - Slow motion

    private func applyTimeScale(_ scale: CGFloat) {
        timeScale = scale
        enemyLayer.speed = scale
    }

    // MARK: - House

    private func setUpHouse() {
        house = HouseController(houseNode: houseNode)

        house.onDamaged = { [weak self] _ in
            self?.effects?.triggerScreenShake(magnitude: 14)
        }
        house.onDestroyed = { [weak self] in
            self?.endRun(didWin: false)
        }

        // The bar is the house's own child now, not a HUD element — see
        // HouseController for why it moved down here.
        house.installHealthBar()
    }

    private func setUpScoring() {
        score.onScoreChanged = { [weak self] value in
            self?.hud?.updateScore(value)
        }
        hud?.updateScore(0)
    }

    private func setUpHouseAgent() {
        let anchor = GKAgent2D()
        let target = houseNode?.position ?? CGPoint(x: sceneRect.midX, y: sceneRect.midY)
        anchor.position = vector_float2(Float(target.x), Float(target.y))
        anchor.maxSpeed = 0
        anchor.maxAcceleration = 0
        houseAgent = anchor
    }

    // MARK: - Wave manager wiring

    private func setUpWaveManager() {
        let manager = WaveManager()
        addChild(manager)

        manager.onSpawnRequest = { [weak self] type in
            self?.spawnEnemy(type: type)
        }
        manager.onWaveChanged = { [weak self] current, total in
            self?.hud?.updateWave(current, of: total)
        }
        manager.onAllWavesCleared = { [weak self] in
            self?.endRun(didWin: true)
        }

        waveManager = manager
        manager.start()
    }

    private func spawnEnemy(type: EnemyType) {
        guard isRunActive, let houseAgent, let zone = spawnZones.randomElement() else { return }

        let enemy = EnemyNode(type: type, spawnPosition: zone.position)
        enemyLayer.addChild(enemy)

        activeEnemies.append(enemy)
        enemy.beginSeeking(houseAgent)
    }

    /// Enemies that have walked all the way in. Unlike bullet-vs-enemy (a
    /// hitscan check, resolved instantly — see CombatResolver), this is a
    /// persistent moving body and remains a fair candidate for a real
    /// SKPhysicsBody contact later; the distance check stands in for now.
    ///
    /// This used to delete the enemy silently. It now hands it off to
    /// `beginHouseAttack`, so reaching the house actually costs the player
    /// something.
    private func resolveEnemiesReachingHouse() {
        guard let houseNode else { return }
        let reachThreshold: CGFloat = 50

        // Collected first, then processed — beginHouseAttack mutates
        // activeEnemies, which isn't safe to do while iterating it.
        let arrivals = activeEnemies.filter { enemy in
            guard !enemy.isResolving else { return false }
            let dx = enemy.position.x - houseNode.position.x
            let dy = enemy.position.y - houseNode.position.y
            return sqrt(dx * dx + dy * dy) <= reachThreshold
        }
        arrivals.forEach(beginHouseAttack)
    }

    /// The enemy stops, plays its attack animation, takes a bite out of the
    /// house partway through the swing, then leaves the field. It's retired
    /// from the wave count up front, at the moment it stops being a threat
    /// the player can still shoot — not when its animation finishes.
    private func beginHouseAttack(_ enemy: EnemyNode) {
        retireFromField(enemy)

        let damage = enemy.type.damageToHouse
        enemy.playAttack(
            onDamage: { [weak self] in self?.house.takeDamage(damage) },
            completion: { [weak enemy] in
                enemy?.run(.sequence([.fadeOut(withDuration: 0.2), .removeFromParent()]))
            }
        )
    }

    /// Drops an enemy out of the targetable/steered set and tells the wave
    /// manager one fewer is outstanding. The node itself may still be on
    /// screen finishing an animation.
    private func retireFromField(_ enemy: EnemyNode) {
        activeEnemies.removeAll { $0 === enemy }
        waveManager.enemyDidLeaveField()
    }

    // MARK: - Combat: hitscan resolution on fire

    private func resolveHit(at target: CGPoint) {
        switch CombatResolver.resolve(target: target, enemies: activeEnemies) {
        case .perfect(let enemy, let damage):
            applyDamage(damage, to: enemy, wasPerfect: true)
        case .normal(let enemy, let damage):
            applyDamage(damage, to: enemy, wasPerfect: false)
        case .miss:
            break
        }
    }

    private func applyDamage(_ amount: CGFloat, to enemy: EnemyNode, wasPerfect: Bool) {
        // EnemyNode plays its own hit-flinch from inside takeDamage; it
        // doesn't kill itself, because death also has to award score and
        // update the wave count, which are this scene's business.
        enemy.takeDamage(amount)

        if wasPerfect {
            effects.spawnPerfectBurst(at: enemy.position)
            perfectShot.trigger()
            // Slight delay so the swish reads as a response to the gunshot
            // rather than a layer smeared on top of it.
            AudioController.shared.play(.perfect, delay: 0.07)
        }

        if enemy.health <= 0 {
            kill(enemy, wasPerfect: wasPerfect)
        }
    }

    private func kill(_ enemy: EnemyNode, wasPerfect: Bool) {
        retireFromField(enemy)
        score.registerKill(wasPerfect: wasPerfect)
        enemy.playDeath { [weak enemy] in
            enemy?.removeFromParent()
        }
    }

    // MARK: - End of run

    private func endRun(didWin: Bool) {
        guard isRunActive else { return }
        isRunActive = false

        waveManager.stop()
        perfectShot.cancel()
        applyTimeScale(1.0)

        // Freezes everything mid-pose rather than deleting it, so the
        // overlay drops onto a still frame of the battlefield.
        enemyLayer.isPaused = true
        aim.setActive(false)

        if didWin {
            score.applyHouseBonus(remainingHP: house.currentHP)
        }

        gameOver.present(GameOverController.Result(
            didWin: didWin,
            waveReached: waveManager.currentWaveNumber,
            totalWaves: waveManager.totalWaves,
            kills: score.kills,
            perfectKills: score.perfectKills,
            houseBonus: score.houseBonus,
            finalScore: score.score
        ))
    }

    /// Straight back into a fresh wave 1, skipping the tutorial — someone who
    /// just finished a run doesn't need teaching again.
    private func restartRun() {
        guard let view, let fresh = GameScene.makeFromFile() else { return }
        view.presentScene(fresh, transition: .fade(withDuration: 0.4))
    }

    private func returnToIntro() {
        guard let view else { return }
        AudioController.shared.playMusic(.intro)
        view.presentScene(IntroScene.make(), transition: .fade(withDuration: 0.5))
    }

    // MARK: - Setup helpers

    private func setUpCamera() {
        let cam = SKCameraNode()
        cam.position = CGPoint(x: sceneRect.midX, y: sceneRect.midY)
        addChild(cam)
        camera = cam
    }

    private func setUpHUD() {
        guard let hudContainer = childNode(withName: "hudContainer") else {
            print("⚠️ GameScene: 'hudContainer' not found.")
            return
        }
        hud = HUDController(hudContainer: hudContainer)
    }

    private func wireWeaponCallbacks() {
        weapon.onFire = { [weak self] muzzle, target in
            guard let self else { return }
            self.effects.fireTracer(from: muzzle, to: target)
            self.effects.spawnSparks(at: target)
            self.effects.showMuzzleFlash(at: muzzle)
            self.effects.triggerScreenShake(magnitude: 6)
            self.aim.punch()
            AudioController.shared.play(.gunshot)
            self.resolveHit(at: target)
        }
        weapon.onAmmoChanged = { [weak self] current, max in
            self?.hud?.updateAmmo(current: current, max: max)
        }
        weapon.onReloadStateChanged = { [weak self] isReloading in
            guard let self else { return }
            if isReloading {
                AudioController.shared.play(.reload)
                self.hud?.beginReload(duration: self.weapon.reloadDuration)
            } else {
                self.hud?.endReload()
            }
        }
    }

    private func computeMuzzleOrigin() -> CGPoint {
        if let marker = childNode(withName: "gunOrigin") {
            return marker.position
        }
        guard let houseNode else { return CGPoint(x: sceneRect.midX, y: sceneRect.midY) }
        return CGPoint(x: houseNode.position.x, y: houseNode.position.y + houseNode.size.height / 2 + 40)
    }

    private func computePlayableBounds() -> CGRect {
        let topMargin: CGFloat = 100
        let bottomMargin: CGFloat = 180
        let sideMargin: CGFloat = 40
        return CGRect(
            x: sceneRect.minX + sideMargin,
            y: sceneRect.minY + bottomMargin,
            width: sceneRect.width - sideMargin * 2,
            height: sceneRect.height - topMargin - bottomMargin
        )
    }

    private func updateShooterRotation() {
        guard let shooterNode else { return }
        let dx = aim.currentAimPoint.x - shooterNode.position.x
        let dy = aim.currentAimPoint.y - shooterNode.position.y
        shooterNode.zRotation = atan2(dy, dx) - .pi / 2
    }

    // MARK: - Touch handling

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        guard !gameOver.isPresented else { return }
        aim.updateAim(to: touch.location(in: self), active: true)
        updateShooterRotation()
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        guard !gameOver.isPresented else { return }
        aim.updateAim(to: touch.location(in: self), active: true)
        updateShooterRotation()
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }

        // The results screen consumes the touch so it can't also be read as a
        // shot at a battlefield that's no longer live.
        if gameOver.handleTouch(at: touch.location(in: self), from: self) { return }
        guard isRunActive else { return }

        aim.setActive(false)
        weapon.handleRelease(muzzle: aim.muzzleOrigin, target: aim.currentAimPoint)
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        aim.setActive(false)
    }

    private func verifySceneSetup() {
        if houseNode == nil {
            print("⚠️ GameScene: 'houseNode' not found.")
        }
        // The code-built screens (intro, tutorial, results) lay themselves out
        // against MenuUI.designSize. If the .sks is ever resized in the editor
        // this catches it here rather than as quietly misplaced menu text.
        if size != MenuUI.designSize {
            print("⚠️ GameScene: scene size \(size) no longer matches MenuUI.designSize \(MenuUI.designSize) — menu layouts assume the latter.")
        }
        if spawnZones.isEmpty {
            print("⚠️ GameScene: no 'spawnZone*' nodes found.")
        }
        print("✅ GameScene loaded: houseNode=\(houseNode != nil), spawnZones=\(spawnZones.count), hud=\(hud != nil)")
    }
}
