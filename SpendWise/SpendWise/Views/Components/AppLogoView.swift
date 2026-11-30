//
//  AppLogoView.swift
//  SpendWise
//
//  The app logo: the SF Symbol "wallet.pass.fill" in a gradient circle.
//  Used on the Login, Sign Up and loading screens.
//

import SwiftUI

struct AppLogoView: View {
    var size: CGFloat = 88

    var body: some View {
        ZStack {
            Circle()
                .fill(Theme.brandGradient)
                .shadow(color: Theme.primary.opacity(0.35), radius: 16, x: 0, y: 8)

            Image(systemName: "wallet.pass.fill")
                .font(.system(size: size * 0.42, weight: .semibold))
                .foregroundStyle(.white)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)   // decorative: the "SpendWise" title next to it is read instead
    }
}

struct AppLogoView_Previews: PreviewProvider {
    static var previews: some View {
        AppLogoView()
            .padding()
    }
}
