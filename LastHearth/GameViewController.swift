import UIKit
import SpriteKit

class GameViewController: UIViewController {

    override func viewDidLoad() {
        super.viewDidLoad()

        guard let skView = self.view as? SKView else {
            fatalError("Root view must be an SKView — check GameViewController.xib / storyboard class.")
        }

        // Launches into the title screen, not straight into a wave. IntroScene
        // hands off to TutorialScene, which loads GameScene.sks — so the game
        // scene is no longer presented from here at all.
        //
        // .aspectFill on every scene: crops rather than letterboxes, and all
        // three screens share GameScene's design space so one scale mode keeps
        // them visually consistent.
        skView.presentScene(IntroScene.make())
    }

    override var prefersStatusBarHidden: Bool { true }
}
