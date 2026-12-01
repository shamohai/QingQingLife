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
  private var layoutChannel: FlutterMethodChannel?

  /// Dart 端通过该通道读取竖栏（摄像头 + 状态栏）占用区域的底边，用于定位右侧操作列。
  static let layoutChannelName = "qingqinglife/duo_layout"

  override func viewDidLoad() {
    super.viewDidLoad()
    let channel = FlutterMethodChannel(name: DuoFlutterViewController.layoutChannelName, binaryMessenger: engine.binaryMessenger)
    channel.setMethodCallHandler { [weak self] call, result in
      guard call.method == "getRailTop" else {
        result(FlutterMethodNotImplemented)
        return
      }
      result(self?.railTop() ?? 0.0)
    }
    layoutChannel = channel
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

  /// 竖栏占用区域的底边（pt）。只取贴顶、位于右半边的遮挡区域（合上态的摄像头 + 状态栏）。
  /// iOS 27.1 以下或读取不到时返回 0，Dart 端按 0 处理。
  private func railTop() -> Double {
    #if compiler(>=6.4)
      if #available(iOS 27.1, *) {
        let width = view.bounds.width
        let bottoms = view.reservedRegions(kind: .occlusion)
          .filter { $0.isActive && $0.frame.minY <= 0 && $0.frame.minX > width / 2 }
          .map { $0.frame.maxY }
        return Double(bottoms.max() ?? 0)
      }
    #endif
    return 0
  }
}
