import SwiftUI

// MARK: - Nutrition

struct NutritionView: View {
    @EnvironmentObject private var store: AppStore

    @State private var nutrientCategory: NutrientCategory = .base
    @State private var showFoodSearch = false
    @State private var showCustomFood = false
    @State private var showScanner = false
    @State private var selectedMoment: MealMoment = .lunch

    private var totals: NutrientValues { store.nutrition.totals }

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    header
                    heroCard
                    waterCard
                    mealsSection
                    nutrientSection
                    scannedSection
                }
                .padding(.horizontal, 18)
                .padding(.top, 8)
                .padding(.bottom, 116)
            }
            .toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: $showFoodSearch) {
                FoodSearchSheet(initialMoment: selectedMoment)
                    .environmentObject(store)
                    .presentationDetents([.large])
                    .presentationDragIndicator(.visible)
                    .presentationCornerRadius(30)
            }
            .sheet(isPresented: $showCustomFood) {
                CustomFoodSheet(initialMoment: selectedMoment)
                    .environmentObject(store)
                    .presentationDetents([.large])
                    .presentationDragIndicator(.visible)
                    .presentationCornerRadius(30)
            }
            .sheet(isPresented: $showScanner) {
                ScannerView()
                    .environmentObject(store)
                    .presentationDetents([.large])
                    .presentationDragIndicator(.visible)
                    .presentationCornerRadius(30)
            }
        }
    }

    // MARK: En-tête

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 3) {
                Text("Nutrition")
                    .font(AppTheme.display(32))
                    .foregroundStyle(AppTheme.textPrimary)
                Text("\(HealthFormatter.number(totals.calories)) kcal consommées • \(HealthFormatter.number(totals.water)) ml")
                    .font(AppTheme.caption(12))
                    .foregroundStyle(AppTheme.textTertiary)
            }
            Spacer()
            Button {
                showScanner = true
            } label: {
                ZStack {
                    Circle().fill(AppTheme.surfaceStrong)
                    Circle().stroke(AppTheme.border, lineWidth: 1)
                    Image(systemName: "barcode.viewfinder")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(Color(hex: "#38bdf8"))
                }
                .frame(width: 40, height: 40)
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: Carte principale

    private var heroCard: some View {
        VStack(spacing: 16) {
            HStack(spacing: 14) {
                Image(systemName: "flame.fill")
                    .font(.system(size: 24, weight: .semibold))
                    .foregroundStyle(AppTheme.brandGradient)
                    .frame(width: 54, height: 54)
                    .background(Circle().fill(AppTheme.surfaceStrong))
                VStack(alignment: .leading, spacing: 2) {
                    Text("Calories enregistrées")
                        .font(AppTheme.caption(11))
                        .foregroundStyle(AppTheme.textSecondary)
                    Text("\(HealthFormatter.number(totals.calories)) kcal")
                        .font(AppTheme.number(28))
                        .foregroundStyle(AppTheme.textPrimary)
                    Text("Aucun objectif nutritionnel défini")
                        .font(AppTheme.caption(10))
                        .foregroundStyle(AppTheme.textTertiary)
                }
                Spacer(minLength: 0)
            }

            HStack(spacing: 8) {
                infoChip(icon: "figure.strengthtraining.traditional", label: "Protéines", value: "\(HealthFormatter.number(totals.protein, decimals: 1)) g", accent: .rose)
                infoChip(icon: "leaf.fill", label: "Fibres", value: "\(HealthFormatter.number(totals["fiber"], decimals: 1)) g", accent: .green)
                infoChip(icon: "drop.fill", label: "Eau", value: "\(HealthFormatter.number(totals.water)) ml", accent: .sky)
            }
        }
        .glassCard(tint: Color(hex: "#4ade80"))
    }

    private func infoChip(icon: String, label: String, value: String, accent: AccentToken) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundStyle(accent.color)
                Text(label)
                    .font(AppTheme.caption(9))
                    .foregroundStyle(AppTheme.textTertiary)
            }
            Text(value)
                .font(AppTheme.headline(12))
                .foregroundStyle(AppTheme.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(AppTheme.surfaceSubtle)
        }
    }

    // MARK: Eau

    private var waterCard: some View {
        HStack(spacing: 16) {
            Image(systemName: "drop.fill")
                .font(.system(size: 32, weight: .medium))
                .foregroundStyle(Color(hex: "#22d3ee"))
                .frame(width: 56, height: 56)
                .background(Circle().fill(Color(hex: "#22d3ee").opacity(0.14)))

            VStack(alignment: .leading, spacing: 6) {
                Text("Hydratation")
                    .font(AppTheme.title(17))
                    .foregroundStyle(AppTheme.textPrimary)
                Text("\(HealthFormatter.number(totals.water)) ml enregistrés aujourd’hui")
                    .font(AppTheme.caption(11))
                    .foregroundStyle(AppTheme.textSecondary)
                HStack(spacing: 6) {
                    waterButton(250)
                    waterButton(500)
                    waterButton(750)
                }
                .padding(.top, 2)
            }

            Spacer(minLength: 0)

            VStack(spacing: 2) {
                Image(systemName: "cup.and.saucer.fill")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Color(hex: "#fbbf24"))
                Text("\(HealthFormatter.number(totals.caffeine))")
                    .font(AppTheme.number(16))
                    .foregroundStyle(AppTheme.textPrimary)
                Text("mg caféine")
                    .font(AppTheme.caption(9))
                    .foregroundStyle(AppTheme.textTertiary)
                Button {
                    store.addCaffeine(80)
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(Color(hex: "#fbbf24"))
                        .padding(6)
                        .background(Circle().fill(Color(hex: "#fbbf24").opacity(0.15)))
                }
                .buttonStyle(.plain)
                .padding(.top, 2)
            }
        }
        .glassCard(tint: Color(hex: "#22d3ee"))
    }

    private func waterButton(_ amount: Double) -> some View {
        Button {
            store.addWater(amount)
            Haptics.impact(.light)
        } label: {
            Text("+\(HealthFormatter.number(amount))")
                .font(AppTheme.caption(10))
                .foregroundStyle(Color(hex: "#22d3ee"))
                .padding(.horizontal, 9)
                .padding(.vertical, 6)
                .background {
                    Capsule().fill(Color(hex: "#22d3ee").opacity(0.13))
                }
        }
        .buttonStyle(.plain)
    }

    // MARK: Repas

    private var mealsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(
                title: "Journal du jour",
                subtitle: "\(store.nutrition.meals.count) entrée(s)",
                action: {
                    showCustomFood = true
                },
                actionLabel: "Personnalisé"
            )

            HStack(spacing: 8) {
                Button {
                    showFoodSearch = true
                } label: {
                    Label("Rechercher", systemImage: "magnifyingglass")
                        .font(AppTheme.caption(12))
                }
                .buttonStyle(GlassButtonStyle(filled: true))

                Button {
                    showScanner = true
                } label: {
                    Label("Scanner", systemImage: "barcode.viewfinder")
                        .font(AppTheme.caption(12))
                }
                .buttonStyle(GlassButtonStyle())
                Spacer()
            }

            if store.nutrition.meals.isEmpty {
                EmptyStateView(
                    icon: "fork.knife",
                    title: "Journal vide",
                    message: "Scannez un produit, cherchez un aliment ou saisissez une entrée personnalisée.",
                    accent: .green,
                    actionLabel: "Ajouter un aliment",
                    action: { showFoodSearch = true }
                )
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(store.nutrition.meals.enumerated()), id: \.element.id) { index, entry in
                        MealRow(entry: entry)
                            .padding(.vertical, 9)
                            .contextMenu {
                                Button(role: .destructive) {
                                    store.removeNutritionEntry(entry)
                                } label: {
                                    Label("Supprimer", systemImage: "trash")
                                }
                            }
                        if index < store.nutrition.meals.count - 1 {
                            Divider().overlay(AppTheme.borderSubtle)
                        }
                    }
                }
                .glassCard()
            }
        }
    }

    // MARK: Nutriments

    private var nutrientSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(
                title: "40 nutriments",
                subtitle: "\(nutrientCategory.label) • \(NutrientCatalog.definitions(for: nutrientCategory).count) valeurs"
            )

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(NutrientCategory.allCases) { category in
                        Button {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                nutrientCategory = category
                            }
                        } label: {
                            TagPill(
                                text: category.shortLabel,
                                icon: category.icon,
                                accent: category.accent,
                                selected: category == nutrientCategory
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            VStack(spacing: 0) {
                ForEach(Array(NutrientCatalog.definitions(for: nutrientCategory).enumerated()), id: \.element.id) { index, nutrient in
                    nutrientRow(nutrient)
                    if index < NutrientCatalog.definitions(for: nutrientCategory).count - 1 {
                        Divider().overlay(AppTheme.borderSubtle)
                    }
                }
            }
            .glassCard(padding: 14)
        }
    }

    private func nutrientRow(_ nutrient: NutrientDefinition) -> some View {
        let value = totals[nutrient.id]
        return HStack {
            HStack {
                Text(nutrient.name)
                    .font(AppTheme.body(12))
                    .foregroundStyle(AppTheme.textPrimary)
                    .lineLimit(1)
                Spacer()
                Text("\(nutrient.formatted(value)) \(nutrient.unit)")
                    .font(AppTheme.number(11))
                    .foregroundStyle(AppTheme.textSecondary)
            }
        }
        .padding(.vertical, 7)
    }

    // MARK: Produits scannés

    private var scannedSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(
                title: "Produits scannés",
                subtitle: store.scannedProducts.isEmpty
                    ? "Aucun produit scanné pour l’instant"
                    : "\(store.scannedProducts.count) produit(s) issu(s) d’Open Food Facts",
                action: { showScanner = true },
                actionLabel: "Scanner"
            )

            if store.scannedProducts.isEmpty {
                HStack(spacing: 10) {
                    IconBubble(icon: "barcode.viewfinder", accent: .sky, size: 34)
                    VStack(alignment: .leading, spacing: 1) {
                        Text("Aucun produit enregistré")
                            .font(AppTheme.headline(13))
                            .foregroundStyle(AppTheme.textPrimary)
                        Text("Scannez un code-barres : le produit sera interrogé en direct dans Open Food Facts, sans produit de démonstration.")
                            .font(AppTheme.caption(10))
                            .foregroundStyle(AppTheme.textTertiary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 0)
                }
                .glassCard(radius: 18, padding: 12)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(store.scannedProducts) { product in
                            Button {
                                store.addNutritionEntry(product.entry(moment: selectedMoment))
                                Haptics.success()
                            } label: {
                                VStack(alignment: .leading, spacing: 8) {
                                    HStack {
                                        Text(product.icon)
                                            .font(.system(size: 22))
                                        Spacer()
                                        Text(product.nutriScore)
                                            .font(.system(size: 10, weight: .bold, design: .rounded))
                                            .foregroundStyle(.white)
                                            .frame(width: 18, height: 18)
                                            .background(Circle().fill(product.accent.color))
                                    }
                                    Text(product.name)
                                        .font(AppTheme.headline(11))
                                        .foregroundStyle(AppTheme.textPrimary)
                                        .lineLimit(2)
                                        .multilineTextAlignment(.leading)
                                        .frame(height: 30, alignment: .topLeading)
                                    Text(product.brand)
                                        .font(AppTheme.caption(9))
                                        .foregroundStyle(AppTheme.textTertiary)
                                        .lineLimit(1)
                                    HStack {
                                        Text("\(HealthFormatter.number(product.nutrients.calories)) kcal")
                                            .font(AppTheme.number(11))
                                            .foregroundStyle(AppTheme.textSecondary)
                                        Spacer()
                                        Image(systemName: "plus.circle.fill")
                                            .font(.system(size: 13))
                                            .foregroundStyle(product.accent.color)
                                    }
                                }
                                .padding(11)
                                .frame(width: 138)
                                .background {
                                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                                        .fill(AppTheme.surface)
                                        .overlay {
                                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                                .strokeBorder(AppTheme.border, lineWidth: 1)
                                        }
                                }
                            }
                            .buttonStyle(.plain)
                            .contextMenu {
                                Button(role: .destructive) {
                                    store.removeScannedProduct(product)
                                } label: {
                                    Label("Retirer", systemImage: "trash")
                                }
                            }
                        }
                    }
                    .padding(.vertical, 2)
                }
            }
        }
    }

}
