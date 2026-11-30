//
//  AppDelegate.swift
//  SpendWise
//
//  SwiftUI apps have no AppDelegate by default. We add one (connected in
//  SpendWiseApp with @UIApplicationDelegateAdaptor) only to start Firebase
//  as early as possible, before any screen asks for Auth or Firestore.
//

import UIKit
import FirebaseCore

final class AppDelegate: NSObject, UIApplicationDelegate {

    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        // Reads GoogleService-Info.plist and connects the app to your Firebase project.
        FirebaseApp.configure()
        return true
    }
}
