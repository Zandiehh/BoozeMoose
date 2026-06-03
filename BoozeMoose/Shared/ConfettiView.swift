import SwiftUI
import UIKit

struct ConfettiView: UIViewRepresentable {
    func makeUIView(context: Context) -> UIView {
        let view = UIView()

        let emitter = CAEmitterLayer()
        emitter.emitterPosition = CGPoint(x: UIScreen.main.bounds.width / 2, y: -100)
        emitter.emitterShape = .line
        emitter.emitterSize = CGSize(width: UIScreen.main.bounds.width, height: 1)

        var cells: [CAEmitterCell] = []
        let colors: [UIColor] = [.red, .green, .blue, .yellow, .purple, .orange, .cyan, .systemPink]
        let textures: [UIImage] = colors.map { createMetallicCircle(color: $0) }

        for texture in textures {
            let cell = CAEmitterCell()
            cell.birthRate = 4
            cell.lifetime = 10
            cell.velocity = 225
            cell.velocityRange = 75
            cell.emissionLongitude = .pi
            cell.emissionRange = .pi / 4
            cell.spin = 3
            cell.spinRange = 2
            cell.scale = 0.1
            cell.contents = texture.cgImage
            cells.append(cell)
        }

        emitter.emitterCells = cells
        view.layer.addSublayer(emitter)

        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
            emitter.birthRate = 0
        }

        return view
    }

    func updateUIView(_ uiView: UIView, context: Context) {}

    private func createMetallicCircle(color: UIColor) -> UIImage {
        let size = CGSize(width: 20, height: 20)
        UIGraphicsBeginImageContextWithOptions(size, false, 0)
        guard let ctx = UIGraphicsGetCurrentContext() else { return UIImage() }
        let rect = CGRect(origin: .zero, size: size)
        ctx.addEllipse(in: rect)
        ctx.clip()
        let gradient = CGGradient(
            colorsSpace: CGColorSpaceCreateDeviceRGB(),
            colors: [color.cgColor, color.withAlphaComponent(0.6).cgColor, color.cgColor] as CFArray,
            locations: [0.0, 0.5, 1.0]
        )!
        let center = CGPoint(x: size.width / 2, y: size.height / 2)
        ctx.drawRadialGradient(gradient, startCenter: center, startRadius: 0,
                               endCenter: center, endRadius: size.width / 2,
                               options: .drawsBeforeStartLocation)
        let image = UIGraphicsGetImageFromCurrentImageContext() ?? UIImage()
        UIGraphicsEndImageContext()
        return image
    }
}
