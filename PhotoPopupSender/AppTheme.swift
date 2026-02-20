//
//  AppTheme.swift
//  PhotoPopupSender
//
//  Centralised design-tokens: kleuren, afmetingen en typografie.
//

import SwiftUI

/// Gedeelde ontwerpwaarden die door de hele app worden gebruikt.
enum AppTheme {

    // MARK: - Kleuren
    /// Primaire accentkleur (blauw-indigo tint).
    static let accent = Color.accentColor          // volgt de systeemaccentkleur (instelbaar via Assets)

    /// Achtergrond voor schermen (lichtgrijs op light mode, zwart op dark mode).
    static let pageBackground = Color(.systemGroupedBackground)

    /// Achtergrond voor kaarten / GroupBox-containers.
    static let cardBackground  = Color(.secondarySystemGroupedBackground)

    /// Kleur voor labels die secundaire informatie tonen.
    static let secondaryLabel  = Color(.secondaryLabel)

    // MARK: - Hoekradius
    static let cornerRadiusSmall:  CGFloat = 10
    static let cornerRadiusMedium: CGFloat = 14
    static let cornerRadiusLarge:  CGFloat = 20

    // MARK: - Schaduwen
    static let cardShadowColor  = Color(.sRGBLinear, white: 0, opacity: 0.08)
    static let cardShadowRadius: CGFloat = 8
    static let cardShadowY:      CGFloat = 3

    // MARK: - Padding / spacing
    static let pagePadding:    CGFloat = 16
    static let sectionSpacing: CGFloat = 20
    static let itemSpacing:    CGFloat = 12
}
