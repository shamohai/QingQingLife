import Flutter
import UIKit
import iphone_duo

class SceneDelegate: FlutterSceneDelegate {

}

/// iPhone Duo 方向修正，继承 iphone_duo 的 DuoFlutterViewController（负责竖栏行为）。
///
/// 合上时 Flutter 锁定竖屏；展开后系统沿用合上时缓存的方向限制，界面会转错。
/// 铰链离开「合上」时同时清除 ViewController 的掩码和场景的几何偏好。
/// UIHinge 只在 iOS 27.1 SDK（Xcode 27 / Swift 6.4）中存在，低版本编译时跳过。
class DuoOrientationViewController: DuoFlutterViewController {
  private var isHingeOpen = false

  override func viewDidLoad() {
    super.viewDidLoad()
    #if compiler(>=6.4)
      if #available(iOS 27.1, *) {
        let interaction = UIHingeInteraction { [weak self] _, update in
          self?.hingeDidUpdate(update.hinge)
        }
        view.addInteraction(interaction)
      }
    #endif
  }

  #if compiler(>=6.4)
    @available(iOS 27.1, *)
    private func hingeDidUpdate(_ hinge: UIHinge?) {
      let isOpen = hinge.map { $0.status != .closed && $0.status != .unknown } ?? false
      guard isOpen != isHingeOpen else { return }
      isHingeOpen = isOpen
      setNeedsUpdateOfSupportedInterfaceOrientations()
      // Flutter 同时把竖屏锁存为场景的几何偏好，展开到内屏时系统会用它。
      if isOpen, let windowScene = view.window?.windowScene {
        windowScene.requestGeometryUpdate(.iOS(interfaceOrientations: .all))
      }
    }
  #endif

  override var supportedInterfaceOrientations: UIInterfaceOrientationMask {
    isHingeOpen ? .all : super.supportedInterfaceOrientations
  }
}
