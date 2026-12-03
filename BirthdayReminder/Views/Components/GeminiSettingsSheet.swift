import SwiftUI

public struct GeminiSettingsSheet: View {
    public let onDismiss: () -> Void

    @ObservedObject private var geminiService = GeminiWishService.shared
    @State private var apiKeyInput: String = ""
    @State private var showKey: Bool = false

    public init(onDismiss: @escaping () -> Void) {
        self.onDismiss = onDismiss
    }

    public var body: some View {
        NavigationStack {
            Form {
                Section(
                    header: Text("Gemini API Configuration"),
                    footer: Text("Power personalized birthday wishes and tone rewrites with Gemini 4 Hydrogen. Your key is stored securely in your iPhone's Keychain and never leaves this device except to call Google's Gemini API.")
                ) {
                    HStack {
                        Group {
                            if showKey {
                                TextField("Paste Gemini API key", text: $apiKeyInput)
                                    .textInputAutocapitalization(.never)
                                    .autocorrectionDisabled()
                            } else {
                                SecureField("Paste Gemini API key", text: $apiKeyInput)
                                    .textInputAutocapitalization(.never)
                                    .autocorrectionDisabled()
                            }
                        }

                        Button(action: { showKey.toggle() }) {
                            Image(systemName: showKey ? "eye.slash" : "eye")
                                .foregroundColor(.secondary)
                        }
                        .buttonStyle(BorderlessButtonStyle())
                    }

                    if let keyURL = URL(string: "https://aistudio.google.com/apikey") {
                        Link(destination: keyURL) {
                            HStack {
                                Image(systemName: "key.fill")
                                Text("Get a free key from Google AI Studio")
                                Spacer()
                                Image(systemName: "arrow.up.right.square")
                                    .font(.caption)
                            }
                        }
                    }
                }

                if geminiService.hasApiKey {
                    Section {
                        Button(role: .destructive) {
                            geminiService.clearApiKey()
                            apiKeyInput = ""
                            onDismiss()
                        } label: {
                            Text("Remove Saved API Key")
                        }
                    }
                }
            }
            .navigationTitle("Gemini AI Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", action: onDismiss)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        geminiService.saveApiKey(apiKeyInput)
                        onDismiss()
                    }
                    .fontWeight(.bold)
                }
            }
            .onAppear {
                apiKeyInput = geminiService.getApiKey()
            }
        }
    }
}
