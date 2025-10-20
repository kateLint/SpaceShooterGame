//
//  GameViewController.swift
//  SpaceShooterGame iOS
//
//  Created by Keren Lint on 20/10/2025.
//

import UIKit
import SpriteKit
// GameplayKit is not used in this simplified setup

class GameViewController: UIViewController {

    override func viewDidLoad() {
        super.viewDidLoad()
        
        // Create the scene programmatically sized to the view
        let skView = self.view as! SKView
        let scene = GameScene(size: skView.bounds.size)

        // Present the scene
        skView.presentScene(scene)
        
        skView.ignoresSiblingOrder = true
        skView.showsFPS = true
        skView.showsNodeCount = true
    }

    override var supportedInterfaceOrientations: UIInterfaceOrientationMask {
        if UIDevice.current.userInterfaceIdiom == .phone {
            return .allButUpsideDown
        } else {
            return .all
        }
    }

    override var prefersStatusBarHidden: Bool {
        return true
    }
}
