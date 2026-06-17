import Foundation
#if canImport(FirebaseAuth)
import FirebaseAuth
#endif
#if canImport(FirebaseCore)
import FirebaseCore
#endif

final class FirebaseRecipeImportService: RecipeImportServiceProtocol {
    private let session: URLSession
    private let region: String

    init(session: URLSession = .shared, region: String = "europe-west1") {
        self.session = session
        self.region = region
    }

    func parseRecipeText(rawText: String, language: AppLanguage) async throws -> ImportedRecipeDraft {
        var idToken: String?

        #if canImport(FirebaseAuth)
        guard let currentUser = Auth.auth().currentUser else {
            print("Recipe import auth debug: Auth.auth().currentUser is nil")
            throw RecipeImportServiceError.authenticationRequired
        }

        do {
            let tokenResult = try await currentUser.getIDTokenResult(forcingRefresh: true)
            print("Recipe import auth debug: refreshed Firebase token for uid \(currentUser.uid), expires at \(tokenResult.expirationDate)")
            idToken = tokenResult.token
        } catch {
            print("Recipe import auth debug: token refresh failed for uid \(currentUser.uid): \(error)")
            throw RecipeImportServiceError.authenticationRequired
        }
        #endif

        var payload: [String: Any] = [
            "rawText": rawText,
            "language": language.rawValue
        ]
        if let idToken {
            payload["idToken"] = idToken
        }

        do {
            let response = try await sendHTTPRequest(payload: payload, bearerToken: idToken)
            guard let responseObject = response as? [String: Any] else {
                throw RecipeImportServiceError.invalidResponse
            }

            return try decodeDraft(from: responseObject)
        } catch let error as RecipeImportServiceError {
            if case .authenticationRequired = error {
                print("Recipe import auth debug: HTTP endpoint returned unauthenticated for current Firebase session")
            }
            throw error
        } catch {
            throw error
        }
    }

    private func sendHTTPRequest(payload: [String: Any], bearerToken: String?) async throws -> Any {
        let requestURL = try makeEndpointURL()
        var request = URLRequest(url: requestURL)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if let bearerToken, !bearerToken.isEmpty {
            request.setValue("Bearer \(bearerToken)", forHTTPHeaderField: "Authorization")
        }
        request.httpBody = try JSONSerialization.data(withJSONObject: payload)

        let (data, response) = try await session.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw RecipeImportServiceError.invalidResponse
        }

        if httpResponse.statusCode == 401 {
            print("Recipe import auth debug: HTTP endpoint returned status 401")
            throw RecipeImportServiceError.authenticationRequired
        }

        guard (200...299).contains(httpResponse.statusCode) else {
            let body = String(data: data, encoding: .utf8) ?? "<non-utf8>"
            print("Recipe import HTTP debug: status \(httpResponse.statusCode), body: \(body)")
            throw RecipeImportServiceError.invalidResponse
        }

        return try JSONSerialization.jsonObject(with: data)
    }

    private func makeEndpointURL() throws -> URL {
        #if canImport(FirebaseCore)
        guard let projectID = FirebaseApp.app()?.options.projectID else {
            throw RecipeImportServiceError.invalidResponse
        }
        #else
        throw RecipeImportServiceError.invalidResponse
        #endif

        guard let url = URL(string: "https://\(region)-\(projectID).cloudfunctions.net/parseRecipeTextHttp") else {
            throw RecipeImportServiceError.invalidResponse
        }

        return url
    }
    private func decodeDraft(from response: [String: Any]) throws -> ImportedRecipeDraft {
        let title = (response["title"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let servings = response["servings"] as? Int
        let warnings = (response["warnings"] as? [String] ?? [])
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        guard let ingredientPayloads = response["ingredients"] as? [[String: Any]],
              let stepPayloads = response["steps"] as? [[String: Any]] else {
            throw RecipeImportServiceError.invalidResponse
        }

        let ingredients = ingredientPayloads.map { item in
            ImportedIngredientDraft(
                name: (item["name"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "",
                quantity: valueAsString(item["quantity"]),
                unit: (item["unit"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines),
                originalText: (item["originalText"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)
            )
        }

        let steps = stepPayloads.enumerated().map { index, item in
            ImportedStepDraft(
                order: (item["order"] as? Int) ?? (index + 1),
                instruction: (item["instruction"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "",
                durationMinutes: item["durationMinutes"] as? Int,
                originalText: (item["originalText"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)
            )
        }

        return ImportedRecipeDraft(
            title: title,
            servings: servings,
            ingredients: ingredients.isEmpty ? [ImportedIngredientDraft()] : ingredients,
            steps: steps.isEmpty ? [ImportedStepDraft(order: 1)] : steps.sorted { $0.order < $1.order },
            warnings: warnings
        )
    }

    private func valueAsString(_ value: Any?) -> String? {
        switch value {
        case let string as String:
            let trimmed = string.trimmingCharacters(in: .whitespacesAndNewlines)
            return trimmed.isEmpty ? nil : trimmed
        case let int as Int:
            return String(int)
        case let double as Double:
            let formatter = NumberFormatter()
            formatter.numberStyle = .decimal
            formatter.minimumFractionDigits = 0
            formatter.maximumFractionDigits = 2
            return formatter.string(from: NSNumber(value: double))
        default:
            return nil
        }
    }
}

enum RecipeImportServiceError: Error {
    case invalidResponse
    case authenticationRequired
}
