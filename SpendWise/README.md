# SpendWise – Personal Expense Tracker

A SwiftUI expense tracker for iOS 16+ with Firebase Authentication, Cloud Firestore and Swift Charts.

- **MVVM** with Swift concurrency: `@MainActor` ViewModels, two actors (`CategoryStore`, `ExpenseService`), async/await for every Firebase call, real-time Firestore listeners bridged to `AsyncStream`.
- **Features:** sign up / log in / auto-login, home dashboard, add / edit / delete expenses, history with search and category filter, categories from `categories.json`.
- **★ Monthly Budget Guard:** animated budget bar (green / orange / red), daily safe-to-spend, warnings before an expense takes you to 80% or 100%.
- **★ Spending Insights:** category and daily bar charts (Swift Charts), month selector, auto-generated insight cards.

## Run it

1. Open `SpendWise.xcodeproj` in Xcode 15 or newer. The Firebase package (10.24.0) is already linked; Xcode downloads it on first open.
2. Create a Firebase project, enable **Email/Password** sign-in, create a **Firestore** database and publish the rules in `firestore.rules`.
3. Register an iOS app with bundle ID `com.example.SpendWise`, download **GoogleService-Info.plist** and drag it into the `SpendWise` group (target ticked).
4. Choose an iPhone simulator and press **⌘R**.

`GUIDE.md` has everything else: the file tree, every file in full, the Concepts Map for the viva, the step-by-step Firebase checklist, security rules, index notes and a 31-step test plan.
