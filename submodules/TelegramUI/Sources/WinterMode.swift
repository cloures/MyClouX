import Foundation
import UIKit
import QuartzCore

/// Lightweight, non-interactive snow overlay used by MyClouX Winter Mode.
final class WinterSnowOverlayView: UIView {
    static let preferenceKey = "mycloux.winterMode.enabled"
    static let changedNotification = Notification.Name("MyClouXWinterModeChanged")

    private let snowLayer = CAEmitterLayer()
    private var changeObserver: NSObjectProtocol?

    static var isEnabled: Bool {
        get {
            return UserDefaults.standard.object(forKey: preferenceKey) as? Bool ?? true
        }
        set {
            UserDefaults.standard.set(newValue, forKey: preferenceKey)
            NotificationCenter.default.post(name: changedNotification, object: nil)
        }
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        self.isUserInteractionEnabled = false
        self.backgroundColor = .clear
        self.clipsToBounds = true

        self.snowLayer.emitterShape = .line
        self.snowLayer.emitterMode = .surface
        self.snowLayer.renderMode = .unordered
        self.snowLayer.emitterPosition = CGPoint(x: 0.0, y: -8.0)
        self.snowLayer.emitterSize = CGSize(width: frame.width, height: 1.0)
        self.snowLayer.birthRate = 1.0
        self.snowLayer.emitterCells = [
            Self.makeSnowCell(size: 3.0, birthRate: 1.2, velocity: 13.0, lifetime: 15.0),
            Self.makeSnowCell(size: 5.0, birthRate: 0.65, velocity: 18.0, lifetime: 13.0),
            Self.makeSnowCell(size: 7.0, birthRate: 0.28, velocity: 22.0, lifetime: 12.0)
        ]
        self.layer.addSublayer(self.snowLayer)
        self.isHidden = !Self.isEnabled

        self.changeObserver = NotificationCenter.default.addObserver(
            forName: Self.changedNotification,
            object: nil,
            queue: .main,
            using: { [weak self] _ in
                self?.isHidden = !Self.isEnabled
            }
        )
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    deinit {
        if let changeObserver {
            NotificationCenter.default.removeObserver(changeObserver)
        }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        self.snowLayer.frame = self.bounds
        self.snowLayer.emitterPosition = CGPoint(x: self.bounds.midX, y: -8.0)
        self.snowLayer.emitterSize = CGSize(width: self.bounds.width, height: 1.0)
    }

    private static func makeSnowCell(size: CGFloat, birthRate: Float, velocity: CGFloat, lifetime: Float) -> CAEmitterCell {
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: size * 2.0, height: size * 2.0))
        let image = renderer.image { context in
            UIColor.white.setFill()
            context.cgContext.fillEllipse(in: CGRect(x: 0.0, y: 0.0, width: size * 2.0, height: size * 2.0))
        }

        let cell = CAEmitterCell()
        cell.contents = image.cgImage
        cell.birthRate = birthRate
        cell.lifetime = lifetime
        cell.velocity = velocity
        cell.velocityRange = velocity * 0.35
        cell.yAcceleration = 2.0
        cell.xAcceleration = 0.0
        cell.emissionLongitude = .pi / 2.0
        cell.emissionRange = .pi / 10.0
        cell.spinRange = 0.35
        cell.scale = 0.45
        cell.scaleRange = 0.22
        cell.alphaSpeed = -0.012
        cell.color = UIColor.white.withAlphaComponent(0.35).cgColor
        return cell
    }
}
