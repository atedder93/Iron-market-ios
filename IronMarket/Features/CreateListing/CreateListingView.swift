import PhotosUI
import SwiftUI
import UIKit

struct CreateListingView: View {
    @Environment(AppContainer.self) private var container
    @Environment(\.dismiss) private var dismiss
    @State private var store: CreateListingStore?

    var body: some View {
        Group {
            if let store {
                CreateListingForm(store: store, onPublished: {
                    container.noteCatalogChanged()
                    Task { await container.myListingsStore.refresh() }
                    dismiss()
                })
            } else {
                ProgressView("Preparing listing form…")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .ironScreenBackground()
            }
        }
        .task {
            guard store == nil else { return }
            let created = container.makeCreateListingStore()
            store = created
            await created.loadCategories()
        }
    }
}

private struct CreateListingForm: View {
    @Bindable var store: CreateListingStore
    var onPublished: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var pickerItems: [PhotosPickerItem] = []

    var body: some View {
        NavigationStack {
            Form {
                photosSection
                detailsSection
                locationSection
                if store.isPublishing, let progress = store.progressMessage {
                    Section {
                        HStack(spacing: 10) {
                            ProgressView()
                            Text(progress)
                                .foregroundStyle(Theme.secondaryInk)
                        }
                    }
                }
                if let errorMessage = store.errorMessage {
                    Section {
                        Text(errorMessage)
                            .foregroundStyle(Theme.accent)
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .ironScreenBackground()
            .navigationTitle("Post a Listing")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(Theme.surface, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .disabled(store.isPublishing)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Post") {
                        Task { await submit() }
                    }
                    .disabled(store.isPublishing)
                    .fontWeight(.semibold)
                }
            }
            .interactiveDismissDisabled(store.isPublishing)
        }
    }

    private var photosSection: some View {
        Section {
            if store.photos.isEmpty {
                Text("Add up to 6 photos. The first photo is the cover.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.secondaryInk)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(Array(store.photos.enumerated()), id: \.element.id) { index, photo in
                            photoThumbnail(photo, index: index)
                        }
                    }
                    .padding(.vertical, 4)
                }
            }

            PhotosPicker(
                selection: $pickerItems,
                maxSelectionCount: max(store.remainingPhotoSlots, 1),
                matching: .images
            ) {
                Label(
                    store.photos.isEmpty ? "Add Photos" : "Add More Photos",
                    systemImage: "photo.on.rectangle.angled"
                )
            }
            .disabled(store.remainingPhotoSlots == 0 || store.isPublishing)
            .onChange(of: pickerItems) { _, items in
                Task { await importPhotos(items) }
            }

            if let photosError = store.fieldErrors["photos"] {
                Text(photosError)
                    .font(.caption)
                    .foregroundStyle(Theme.accent)
            }
        } header: {
            Text("Photos")
        }
    }

    private func photoThumbnail(_ photo: DraftListingPhoto, index: Int) -> some View {
        ZStack(alignment: .topTrailing) {
            thumbnailImage(photo.jpegData)
                .frame(width: 92, height: 92)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay(alignment: .bottomLeading) {
                    if index == 0 {
                        Text("Cover")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(Theme.onAccent)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 3)
                            .background(Theme.accent)
                            .clipShape(Capsule())
                            .padding(6)
                    }
                }

            Button {
                store.removePhoto(id: photo.id)
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.title3)
                    .symbolRenderingMode(.palette)
                    .foregroundStyle(Theme.onAccent, Theme.gunmetal)
            }
            .offset(x: 6, y: -6)
            .accessibilityLabel("Remove photo \(index + 1)")
        }
        .overlay(alignment: .bottom) {
            HStack {
                Button {
                    store.movePhoto(id: photo.id, by: -1)
                } label: {
                    Image(systemName: "chevron.left")
                }
                .disabled(index == 0)
                Spacer()
                Button {
                    store.movePhoto(id: photo.id, by: 1)
                } label: {
                    Image(systemName: "chevron.right")
                }
                .disabled(index == store.photos.count - 1)
            }
            .font(.caption.weight(.bold))
            .foregroundStyle(Theme.onGunmetal)
            .padding(6)
            .background(Theme.gunmetal.opacity(0.72))
        }
    }

    @ViewBuilder
    private func thumbnailImage(_ data: Data) -> some View {
        if let image = UIImage(data: data) {
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
        } else {
            Theme.gunmetal
        }
    }

    private var detailsSection: some View {
        Section("Details") {
            TextField("Title", text: $store.draft.title)
            fieldError("title")

            Picker("Category", selection: $store.draft.categoryId) {
                Text("Select").tag(Optional<UUID>.none)
                ForEach(store.categories) { category in
                    Text(category.name).tag(Optional(category.id))
                }
            }
            fieldError("category")

            TextField("Price (USD)", text: $store.draft.priceText)
                .keyboardType(.decimalPad)
            fieldError("price")

            Picker("Condition", selection: $store.draft.condition) {
                ForEach(ListingCondition.allCases) { condition in
                    Text(condition.rawValue).tag(condition)
                }
            }

            TextField("Year", text: $store.draft.yearText)
                .keyboardType(.numberPad)
            fieldError("year")

            TextField("Make", text: $store.draft.make)
            TextField("Model", text: $store.draft.model)

            HStack {
                TextField("Usage", text: $store.draft.usageText)
                    .keyboardType(.numberPad)
                Picker("Unit", selection: $store.draft.usageUnit) {
                    ForEach(ListingUsageUnit.allCases) { unit in
                        Text(unit.label).tag(unit)
                    }
                }
                .pickerStyle(.segmented)
                .frame(maxWidth: 180)
            }
            fieldError("usage")

            TextField("Description", text: $store.draft.description, axis: .vertical)
                .lineLimit(4...10)
            fieldError("description")
        }
    }

    private var locationSection: some View {
        Section("Location") {
            TextField("City", text: $store.draft.city)
                .textInputAutocapitalization(.words)
                .onChange(of: store.draft.city) { _, _ in
                    store.locationDidChange()
                }
            fieldError("city")

            TextField("State / Region", text: $store.draft.region)
                .textInputAutocapitalization(.characters)
                .onChange(of: store.draft.region) { _, _ in
                    store.locationDidChange()
                }
            fieldError("region")

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(Metro.presets) { metro in
                        Button(metro.label) {
                            store.applyPreset(metro)
                        }
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .foregroundStyle(isSelected(metro) ? Theme.onAccent : Theme.ink)
                        .background(isSelected(metro) ? Theme.accent : Theme.chipFill)
                        .clipShape(Capsule())
                    }
                }
            }

            if let latitude = store.draft.latitude, let longitude = store.draft.longitude {
                Text("Coordinates \(latitude.formatted(.number.precision(.fractionLength(4)))), \(longitude.formatted(.number.precision(.fractionLength(4))))")
                    .font(.caption)
                    .foregroundStyle(Theme.secondaryInk)
            } else {
                Text("City and state are geocoded when you post so the listing appears in nearby searches.")
                    .font(.caption)
                    .foregroundStyle(Theme.secondaryInk)
            }
        }
    }

    @ViewBuilder
    private func fieldError(_ key: String) -> some View {
        if let message = store.fieldErrors[key] {
            Text(message)
                .font(.caption)
                .foregroundStyle(Theme.accent)
        }
    }

    private func isSelected(_ metro: Metro) -> Bool {
        store.draft.city.compare(metro.name, options: .caseInsensitive) == .orderedSame
            && store.draft.region.compare(metro.region, options: .caseInsensitive) == .orderedSame
    }

    private func importPhotos(_ items: [PhotosPickerItem]) async {
        guard !items.isEmpty else { return }
        var payloads: [Data] = []
        for item in items {
            if let data = try? await item.loadTransferable(type: Data.self) {
                payloads.append(data)
            }
        }
        store.addJPEGPhotos(payloads)
        pickerItems = []
    }

    private func submit() async {
        let published = await store.publish()
        if published {
            onPublished()
        }
    }
}
