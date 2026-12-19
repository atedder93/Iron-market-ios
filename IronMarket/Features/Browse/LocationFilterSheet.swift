import SwiftUI

struct LocationFilterSheet: View {
    @Bindable var viewModel: BrowseViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section("Current location") {
                    Button {
                        Task {
                            await viewModel.useDeviceLocation()
                        }
                    } label: {
                        HStack {
                            Label("Use My Location", systemImage: "location.fill")
                            Spacer()
                            if viewModel.filter.locationSource == .device {
                                Image(systemName: "checkmark")
                                    .foregroundStyle(Theme.accent)
                            }
                        }
                    }
                    if viewModel.locationManager.isRequesting {
                        ProgressView("Finding your location…")
                    }
                    if let message = viewModel.locationManager.lastErrorMessage {
                        Text(message)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }

                Section("Cities") {
                    ForEach(Metro.presets) { metro in
                        Button {
                            Task { await viewModel.selectMetro(metro) }
                        } label: {
                            HStack {
                                Text(metro.label)
                                    .foregroundStyle(Theme.ink)
                                Spacer()
                                if case .metro(let selected) = viewModel.filter.locationSource, selected.id == metro.id {
                                    Image(systemName: "checkmark")
                                        .foregroundStyle(Theme.accent)
                                }
                            }
                        }
                    }
                }

                Section("Radius") {
                    ForEach(SearchRadius.allCases) { radius in
                        Button {
                            Task { await viewModel.selectRadius(radius) }
                        } label: {
                            HStack {
                                Text(radius.label)
                                    .foregroundStyle(Theme.ink)
                                Spacer()
                                if viewModel.filter.radius == radius {
                                    Image(systemName: "checkmark")
                                        .foregroundStyle(Theme.accent)
                                }
                            }
                        }
                    }
                }

                if viewModel.filter.isLocationActive {
                    Section {
                        Button("Clear location filter", role: .destructive) {
                            Task { await viewModel.clearLocation() }
                        }
                    }
                }
            }
            .navigationTitle("Location")
            .navigationBarTitleDisplayMode(.inline)
            .scrollContentBackground(.hidden)
            .background(Theme.background)
            .toolbarBackground(Theme.surface, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .onChange(of: viewModel.locationManager.currentCoordinate) { _, _ in
                Task { await viewModel.applyDeviceCoordinateIfAvailable() }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
