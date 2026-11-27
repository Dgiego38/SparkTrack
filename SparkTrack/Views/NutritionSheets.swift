import SwiftUI
import UIKit

// MARK: - Recherche d'aliment

struct FoodSearchSheet: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    var initialMoment: MealMoment = .lunch

    @State private var query: String = ""
    @State private var selected: FoodItem?
    @State private var quantity: Double = 100
    @State private var moment: MealMoment = .lunch

    private var results: [FoodItem] {
        FoodDatabase.search(query)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                searchBar
                    .padding(.horizontal, 18)
                    .padding(.top, 8)
                    .padding(.bottom, 10)

                if let selected {
                    selectedPanel(selected)
                } else {
                    ScrollView(showsIndicators: false) {
                        VStack(spacing: 8) {
                            ForEach(results) { item in
                                Button {
                                    withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                                        selected = item
                                        quantity = item.defaultQuantity
                                        moment = initialMoment
                                    }
                                    Haptics.selection()
                                } label: {
                                    foodRow(item)
                                }
                                .buttonStyle(.plain)
                            }

                            if results.isEmpty {
                                EmptyStateView(
                                    icon: "carrot.fill",
                                    title: "Aliment introuvable",
                                    message: "Utilisez la saisie personnalisée ou scannez un code-barres.",
                                    accent: .green
                                )
                                .padding(.top, 12)
                            }
                        }
                        .padding(.horizontal, 18)
                        .padding(.bottom, 24)
                    }
                }
            }
            .background(LiquidBackground(accent: .green).ignoresSafeArea())
            .navigationTitle("Recherche alimentaire")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Fermer") { dismiss() }
                        .foregroundStyle(AppTheme.textSecondary)
                }
            }
        }
    }

    private var searchBar: some View {
        HStack(spacing: 9) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(AppTheme.textTertiary)
            TextField("Poulet, riz, avocat, café…", text: $query)
                .font(AppTheme.body(14))
                .foregroundStyle(AppTheme.textPrimary)
                .autocorrectionDisabled()
            if !query.isEmpty {
                Button {
                    query = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(AppTheme.textTertiary)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(AppTheme.surface)
                .overlay {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(AppTheme.border, lineWidth: 1)
                }
        }
    }

    private func foodRow(_ item: FoodItem) -> some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .fill(AppTheme.surfaceSubtle)
                Text(item.emoji)
                    .font(.system(size: 21))
            }
            .frame(width: 44, height: 44)

            VStack(alignment: .leading, spacing: 2) {
                Text(item.name)
                    .font(AppTheme.headline(13))
                    .foregroundStyle(AppTheme.textPrimary)
                    .lineLimit(1)
                Text("\(HealthFormatter.number(item.per100.calories)) kcal / 100 \(item.unit) • P \(HealthFormatter.number(item.per100.protein, decimals: 1)) g")
                    .font(AppTheme.caption(10))
                    .foregroundStyle(AppTheme.textTertiary)
                    .lineLimit(1)
            }

            Spacer(minLength: 4)

            Image(systemName: "plus.circle.fill")
                .font(.system(size: 18))
                .foregroundStyle(Color(hex: "#4ade80"))
        }
        .padding(10)
        .background {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(AppTheme.surface)
                .overlay {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .strokeBorder(AppTheme.border, lineWidth: 1)
                }
        }
    }

    private func selectedPanel(_ item: FoodItem) -> some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 12) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(AppTheme.surfaceSubtle)
                        Text(item.emoji)
                            .font(.system(size: 30))
                    }
                    .frame(width: 58, height: 58)

                    VStack(alignment: .leading, spacing: 3) {
                        Text(item.name)
                            .font(AppTheme.title(18))
                            .foregroundStyle(AppTheme.textPrimary)
                            .fixedSize(horizontal: false, vertical: true)
                        Text("Valeurs pour 100 \(item.unit)")
                            .font(AppTheme.caption(11))
                            .foregroundStyle(AppTheme.textTertiary)
                    }
                    Spacer(minLength: 0)
                    Button {
                        withAnimation(.easeOut(duration: 0.2)) {
                            selected = nil
                        }
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(AppTheme.textTertiary)
                    }
                    .buttonStyle(.plain)
                }

                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Quantité")
                            .font(AppTheme.caption(11))
                            .foregroundStyle(AppTheme.textSecondary)
                        Spacer()
                        Text("\(HealthFormatter.number(quantity, decimals: 0)) \(item.unit)")
                            .font(AppTheme.number(16))
                            .foregroundStyle(AppTheme.textPrimary)
                    }

                    HStack(spacing: 8) {
                        quantityButton(-50, item: item)
                        quantityButton(-10, item: item)
                        quantityButton(10, item: item)
                        quantityButton(50, item: item)
                    }

                    Slider(value: $quantity, in: 5...500, step: 5)
                        .tint(Color(hex: "#4ade80"))
                }
                .padding(14)
                .background {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(AppTheme.surfaceSubtle)
                }

                Picker("Moment", selection: $moment) {
                    ForEach(MealMoment.allCases) { moment in
                        Text(moment.shortLabel).tag(moment)
                    }
                }
                .pickerStyle(.segmented)

                let nutrients = item.nutrients(for: quantity)
                HStack(spacing: 8) {
                    previewTile(title: "Calories", value: HealthFormatter.number(nutrients.calories), unit: "kcal", accent: .orange)
                    previewTile(title: "Protéines", value: HealthFormatter.number(nutrients.protein, decimals: 1), unit: "g", accent: .rose)
                    previewTile(title: "Glucides", value: HealthFormatter.number(nutrients.carbs, decimals: 1), unit: "g", accent: .amber)
                    previewTile(title: "Lipides", value: HealthFormatter.number(nutrients.fat, decimals: 1), unit: "g", accent: .sky)
                }

                Button {
                    store.addNutritionEntry(item.entry(quantity: quantity, moment: moment))
                    Haptics.success()
                    dismiss()
                } label: {
                    Label("Ajouter \(HealthFormatter.number(nutrients.calories)) kcal", systemImage: "plus")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(GlassButtonStyle(filled: true))
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 30)
        }
    }

    private func quantityButton(_ delta: Double, item: FoodItem) -> some View {
        Button {
            quantity = max(5, min(quantity + delta, 1000))
        } label: {
            Text(delta > 0 ? "+\(Int(delta))" : "\(Int(delta))")
                .font(AppTheme.caption(11))
                .foregroundStyle(AppTheme.textSecondary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 7)
                .background {
                    Capsule().fill(AppTheme.surface)
                }
        }
        .buttonStyle(.plain)
    }

    private func previewTile(title: String, value: String, unit: String, accent: AccentToken) -> some View {
        VStack(spacing: 2) {
            Text(value)
                .font(AppTheme.number(14))
                .foregroundStyle(AppTheme.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(title)
                .font(AppTheme.caption(9))
                .foregroundStyle(AppTheme.textTertiary)
                .lineLimit(1)
            Text(unit)
                .font(AppTheme.caption(8))
                .foregroundStyle(accent.color)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 9)
        .background {
            RoundedRectangle(cornerRadius: 13, style: .continuous)
                .fill(accent.color.opacity(0.10))
        }
    }
}

// MARK: - Saisie personnalisée

struct CustomFoodSheet: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    var initialMoment: MealMoment = .lunch

    @State private var name: String = ""
    @State private var calories: String = ""
    @State private var protein: String = ""
    @State private var carbs: String = ""
    @State private var fat: String = ""
    @State private var water: String = ""
    @State private var caffeine: String = ""
    @State private var moment: MealMoment = .lunch

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    field("Nom de l’aliment", text: $name, placeholder: "Ex. Salade maison")
                    field("Calories (kcal)", text: $calories, placeholder: "0", keyboard: .decimalPad)

                    Picker("Moment", selection: $moment) {
                        ForEach(MealMoment.allCases) { moment in
                            Text(moment.shortLabel).tag(moment)
                        }
                    }
                    .pickerStyle(.segmented)

                    HStack(spacing: 10) {
                        field("Protéines (g)", text: $protein, placeholder: "0", keyboard: .decimalPad)
                        field("Glucides (g)", text: $carbs, placeholder: "0", keyboard: .decimalPad)
                    }
                    HStack(spacing: 10) {
                        field("Lipides (g)", text: $fat, placeholder: "0", keyboard: .decimalPad)
                        field("Eau (ml)", text: $water, placeholder: "0", keyboard: .decimalPad)
                    }
                    field("Caféine (mg)", text: $caffeine, placeholder: "0", keyboard: .decimalPad)

                    Button {
                        save()
                    } label: {
                        Label("Ajouter au journal", systemImage: "plus")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(GlassButtonStyle(filled: true))
                    .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    .opacity(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0.5 : 1)
                }
                .padding(20)
            }
            .background(LiquidBackground(accent: .green).ignoresSafeArea())
            .navigationTitle("Entrée personnalisée")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Annuler") { dismiss() }
                        .foregroundStyle(AppTheme.textSecondary)
                }
            }
            .onAppear { moment = initialMoment }
        }
    }

    private func field(
        _ label: String,
        text: Binding<String>,
        placeholder: String,
        keyboard: UIKeyboardType = .default
    ) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(label)
                .font(AppTheme.caption(11))
                .foregroundStyle(AppTheme.textSecondary)
            TextField(placeholder, text: text)
                .font(AppTheme.body(15))
                .foregroundStyle(AppTheme.textPrimary)
                .keyboardType(keyboard)
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(AppTheme.surface)
                        .overlay {
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .strokeBorder(AppTheme.border, lineWidth: 1)
                        }
                }
        }
    }

    private func save() {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        var values = NutrientValues()
        values["calories"] = parse(calories)
        values["protein"] = parse(protein)
        values["carbs"] = parse(carbs)
        values["fatTotal"] = parse(fat)
        values["water"] = parse(water)
        values["caffeine"] = parse(caffeine)

        let entry = NutritionEntry(
            moment: moment.rawValue,
            name: trimmed,
            source: "Saisie manuelle",
            icon: "🍽️",
            nutrients: values
        )
        store.addNutritionEntry(entry)
        Haptics.success()
        dismiss()
    }

    private func parse(_ text: String) -> Double {
        let normalized = text
            .replacingOccurrences(of: ",", with: ".")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return Double(normalized) ?? 0
    }
}
