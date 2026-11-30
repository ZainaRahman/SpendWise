//
//  AppError.swift
//  SpendWise
//
//  Every error the user can see. The services turn Firebase errors into these,
//  so screens only ever show friendly, readable messages.
//

import Foundation

enum AppError: LocalizedError, Equatable {
    case invalidInput(String)
    case emailInUse
    case invalidEmail
    case weakPassword
    case wrongCredentials
    case tooManyRequests
    case emailSignInDisabled
    case firebaseNotSetUp
    case network
    case permissionDenied
    case notFound
    case notSignedIn
    case unknown(String)

    /// The text shown on screen (LocalizedError uses this for `localizedDescription`).
    var errorDescription: String? {
        switch self {
        case .invalidInput(let message):
            return message
        case .emailInUse:
            return "An account with this email already exists. Try logging in instead."
        case .invalidEmail:
            return "That email address doesn't look right."
        case .weakPassword:
            return "That password is too weak. Use at least 6 characters."
        case .wrongCredentials:
            return "Email or password is incorrect."
        case .tooManyRequests:
            return "Too many attempts. Please wait a minute and try again."
        case .emailSignInDisabled:
            return "Email/Password sign-in is not enabled in the Firebase console yet."
        case .firebaseNotSetUp:
            return "Firebase is not set up correctly. Check GoogleService-Info.plist."
        case .network:
            return "No internet connection. Check your network and try again."
        case .permissionDenied:
            return "You don't have permission to do that. Please log in again."
        case .notFound:
            return "This expense no longer exists."
        case .notSignedIn:
            return "You're signed out. Please log in again."
        case .unknown(let message):
            return message
        }
    }

    /// Maps any error (usually an NSError coming from Firebase) to an AppError.
    ///
    /// We compare the raw error codes from Firebase's FIRAuthErrors.h and Firestore's
    /// error list instead of Firebase's Swift error types, because those types changed
    /// shape between Firebase 10, 11 and 12. The numbers never changed.
    static func from(_ error: Error) -> AppError {
        if let appError = error as? AppError { return appError }

        let nsError = error as NSError
        switch nsError.domain {
        case "FIRAuthErrorDomain":
            switch nsError.code {
            case 17007: return .emailInUse            // email already in use
            case 17008: return .invalidEmail          // badly formatted email
            case 17026: return .weakPassword          // weak password
            case 17004, 17009, 17011:                 // invalid credential, wrong password, user not found
                return .wrongCredentials
            case 17010: return .tooManyRequests       // too many requests
            case 17006: return .emailSignInDisabled   // provider not enabled in the console
            case 17023: return .firebaseNotSetUp      // invalid API key
            case 17020: return .network               // network error
            case 17005: return .unknown("This account has been disabled.")
            default: break
            }

        case "FIRFirestoreErrorDomain":
            switch nsError.code {
            case 5: return .notFound                  // NOT_FOUND
            case 7: return .permissionDenied          // PERMISSION_DENIED (security rules)
            case 14: return .network                  // UNAVAILABLE (offline)
            case 16: return .notSignedIn              // UNAUTHENTICATED
            default: break
            }

        case NSURLErrorDomain:
            return .network

        default:
            break
        }
        return .unknown(nsError.localizedDescription)
    }
}
