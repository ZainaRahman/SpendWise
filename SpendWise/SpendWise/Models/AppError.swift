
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

    static func from(_ error: Error) -> AppError {
        if let appError = error as? AppError { return appError }

        let nsError = error as NSError
        switch nsError.domain {
        case "FIRAuthErrorDomain":
            switch nsError.code {
            case 17007: return .emailInUse          
            case 17008: return .invalidEmail        
            case 17026: return .weakPassword          
            case 17004, 17009, 17011:               
                return .wrongCredentials
            case 17010: return .tooManyRequests       
            case 17006: return .emailSignInDisabled   
            case 17023: return .firebaseNotSetUp      
            case 17020: return .network               
            case 17005: return .unknown("This account has been disabled.")
            default: break
            }

        case "FIRFirestoreErrorDomain":
            switch nsError.code {
            case 5: return .notFound                  
            case 7: return .permissionDenied          
            case 14: return .network                  
            case 16: return .notSignedIn             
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
