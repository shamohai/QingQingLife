import Flutter
import UIKit

class SceneDelegate: FlutterSceneDelegate {

}

/// iPhone Duo 展开时解除竖屏锁定。
///
/// 合上时 Flutter 会锁定竖屏；展开后系统用合上时缓存的方向限制，会把界面转错。
/// 在铰链离开「合上」时同时清除 ViewController 的掩码和场景的几何偏好。
/// UIHinge 只在 iOS 27.1 SDK（Xcode 27 / Swift 6.4）中存在，低版本编译时跳过。
class DuoFlutterViewController: FlutterViewController {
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
      // 场景仍在外屏、允许程序修改时清除。
      if isOpen, let windowScene = view.window?.windowScene {
        windowScene.requestGeometryUpdate(.iOS(interfaceOrientations: .all))
      }
    }
  #endif

  override var supportedInterfaceOrientations: UIInterfaceOrientationMask {
    isHingeOpen ? .all : super.supportedInterfaceOrientations
  }
}
