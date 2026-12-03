//
//  WeaponController.swift
//  LastHearth
//
//  Created by on 08/09/26.
//
import SpriteKit

/// Owns ammo/reload state and decides whether a touch-release should fire
/// or reload. It subclasses SKNode — and gets added as an invisible child
/// of the scene — purely so it can call `run(SKAction.wait(...))` for the
/// reload timer instead of GameScene manually comparing timestamps inside
/// an update loop.
final class WeaponController: SKNode {

    private(set) var ammo: Int
    let magSize: Int
    private(set) var isReloading = false

    /// No longer private — the HUD's reload ring animates against this
    /// exact duration so the visual and the actual reload finish in sync.
    let reloadDuration: TimeInterval

    var onFire: ((_ muzzle: CGPoint, _ target: CGPoint) -> Void)?
    var onAmmoChanged: ((_ current: Int, _ max: Int) -> Void)?
    var onReloadStateChanged: ((_ isReloading: Bool) -> Void)?

    init(magSize: Int = 6, reloadDuration: TimeInterval = 1.2) {
        self.magSize = magSize
        self.ammo = magSize
        self.reloadDuration = reloadDuration
        super.init()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) not used — WeaponController is created in code, not the Scene Editor.")
    }

    func handleRelease(muzzle: CGPoint, target: CGPoint) {
        guard !isReloading else { return }
        if ammo > 0 {
            fire(from: muzzle, to: target)
        } else {
            startReload()
        }
    }

    private func fire(from muzzle: CGPoint, to target: CGPoint) {
        ammo -= 1
        onAmmoChanged?(ammo, magSize)
        onFire?(muzzle, target)
    }

    private func startReload() {
        isReloading = true
        onReloadStateChanged?(true)

        run(.sequence([
            .wait(forDuration: reloadDuration),
            .run { [weak self] in
                guard let self else { return }
                self.ammo = self.magSize
                self.isReloading = false
                self.onAmmoChanged?(self.ammo, self.magSize)
                self.onReloadStateChanged?(false)
            }
        ]))
    }
}
