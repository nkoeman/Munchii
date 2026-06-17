import UIKit

protocol RecipeOCRServiceProtocol: AnyObject {
    func recognizeText(from image: UIImage, language: AppLanguage) async throws -> String
}
