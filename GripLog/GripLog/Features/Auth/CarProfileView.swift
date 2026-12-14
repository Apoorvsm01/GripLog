import SwiftUI
import PhotosUI

/// "Your car": photo, make, model and race number. Used for sign-up and for editing the profile.
struct CarProfileView: View {
    var isEditing: Bool

    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    private enum Field { case make, model, number }

    @State private var make = ""
    @State private var model = ""
    @State private var number = ""
    @State private var photoItem: PhotosPickerItem?
    @State private var photo: UIImage?
    @State private var loaded = false
    @State private var tick = 0
    @FocusState private var focus: Field?

    var body: some View {
        GLScreen(
            title: "Your car",
            subtitle: "This is how teammates see you.",
            leading: { GLBackButton() },
            bottomBar: {
                PrimaryButton("Continue") { save() }
                    .padding(.horizontal, GL.pad)
                    .padding(.bottom, 8)
            }
        ) {
            VStack(spacing: GL.s16) {
                photoTile

                GroupedCard(dividerInset: 52) {
                    FormRowTextField(icon: "car", label: "Car make", text: $make,
                                     prompt: "Mazda", capitalization: .words)
                        .focused($focus, equals: .make)
                        .submitLabel(.next)
                        .onSubmit { focus = .model }
                    FormRowTextField(icon: "car", label: "Car model", text: $model,
                                     prompt: "MX-5 Miata", capitalization: .words)
                        .focused($focus, equals: .model)
                        .submitLabel(.next)
                        .onSubmit { focus = .number }
                    FormRowTextField(icon: "number.sign", label: "Race number", text: $number,
                                     prompt: "#42", keyboard: .numberPad)
                        .focused($focus, equals: .number)
                }
            }
            .padding(.horizontal, GL.pad)
            .padding(.top, GL.s4)
        }
        .scrollDismissesKeyboard(.interactively)
        .sensoryFeedback(.success, trigger: tick)
        .onAppear {
            guard !loaded else { return }
            loaded = true
            make = store.profile.carMake
            model = store.profile.carModel
            number = store.profile.raceNumber
        }
        .onChange(of: number) { _, new in
            let digits = String(new.filter(\.isNumber).prefix(3))
            if digits != new { number = digits }
        }
        .onChange(of: photoItem) { _, item in
            guard let item else { return }
            Task {
                if let data = try? await item.loadTransferable(type: Data.self),
                   let image = UIImage(data: data) {
                    photo = image
                }
            }
        }
    }

    private var photoTile: some View {
        PhotosPicker(selection: $photoItem, matching: .images) {
            ZStack {
                if let photo {
                    Image(uiImage: photo)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 100, height: 100)
                        .clipped()
                } else {
                    Color.glAccentSoft
                    VStack(spacing: 6) {
                        Image(systemName: "camera")
                            .font(.system(size: 20, weight: .regular))
                        Text("Add photo")
                            .font(.system(size: 11, weight: .semibold))
                    }
                    .foregroundStyle(Color.glLink)
                }
            }
            .frame(width: 100, height: 100)
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(photo == nil ? "Add photo" : "Change photo")
        .frame(maxWidth: .infinity)
    }

    private func save() {
        focus = nil
        tick += 1
        var p = store.profile
        p.carMake = make.trimmingCharacters(in: .whitespacesAndNewlines)
        p.carModel = model.trimmingCharacters(in: .whitespacesAndNewlines)
        p.raceNumber = number
        store.updateProfile(p)
        if isEditing {
            dismiss()
        } else {
            store.finishSignUp()
        }
    }
}

#Preview {
    NavigationStack { CarProfileView(isEditing: false) }
        .environment(AppStore.preview)
        .environment(Router())
}
