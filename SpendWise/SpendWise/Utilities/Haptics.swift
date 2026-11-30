//
//  Haptics.swift
//  SpendWise
//
//  Small vibrations on save, delete and warnings.
//  iOS 17 added `.sensoryFeedback`, but this app targets iOS 16, so we use
//  UIKit's feedback generators, which work on every iOS version we support.
//

import UIKit

/// @MainActor: UIKit objects must only be used on the main thread.
/// Every caller (ViewModels and button actions) is already on the main actor.
@MainActor
enum Haptics {

    /// A saved / updated expense.
    static func success() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    /// Budget warning, or a form with mistakes.
    static func warning() {
        UINotificationFeedbackGenerator().notificationOccurred(.warning)
    }

    /// Something failed (wrong password, no network...).
    static func error() {
        UINotificationFeedbackGenerator().notificationOccurred(.error)
    }

    /// A physical "tap", e.g. deleting a row or pressing the + button.
    static func impact(_ style: UIImpactFeedbackGenerator.FeedbackStyle = .medium) {
        UIImpactFeedbackGenerator(style: style).impactOccurred()
    }

    /// A light tick when a picker or month changes.
    static func selection() {
        UISelectionFeedbackGenerator().selectionChanged()
    }
}
