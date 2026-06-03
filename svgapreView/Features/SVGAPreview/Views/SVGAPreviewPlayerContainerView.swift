import SwiftUI

struct SVGAPreviewPlayerContainerView: UIViewRepresentable {
    let player: SVGAPlayerProviding

    func makeUIView(context: Context) -> UIView {
        let container = UIView()
        container.backgroundColor = UIColor.white.withAlphaComponent(0.06)
        container.layer.cornerRadius = 22
        container.layer.masksToBounds = true

        let hostedPlayerView = player.playerView
        hostedPlayerView.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(hostedPlayerView)

        NSLayoutConstraint.activate([
            hostedPlayerView.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            hostedPlayerView.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            hostedPlayerView.topAnchor.constraint(equalTo: container.topAnchor),
            hostedPlayerView.bottomAnchor.constraint(equalTo: container.bottomAnchor)
        ])
        return container
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        uiView.backgroundColor = UIColor.white.withAlphaComponent(0.06)
    }
}
