import SwiftUI

struct IngredientChipView: View {
    let name: String

    var body: some View {
        MunchiiChip(title: name)
    }
}

struct IngredientChipView_Previews: PreviewProvider {
    static var previews: some View {
        IngredientChipView(name: "Broccolini")
            .padding()
            .background(AppColors.background)
    }
}
