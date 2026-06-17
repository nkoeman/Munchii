import Foundation
import UIKit

struct SelectedRecipeImage: Identifiable, Equatable {
    let id: UUID
    let image: UIImage
    let originalData: Data

    init(id: UUID = UUID(), image: UIImage, originalData: Data) {
        self.id = id
        self.image = image
        self.originalData = originalData
    }
}
