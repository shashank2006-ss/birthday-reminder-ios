import SwiftUI

public struct GeminiWishAssistantView: View {
    public let recipientName: String
    public let turningAge: Int?
    public let platformName: String
    @Binding public var messageText: String

    @ObservedObject private var geminiService = GeminiWishService.shared

    @State private var selectedTone: WishTone = .warm
    @State private var personalNote: String = ""
    @State private var isLoading: Bool = false
    @State private var generatedWishes: [String] = []
    @State private var errorMessage: String? = nil
    @State private var showingKeySheet: Bool = false

    public init(
        recipientName: String,
        turningAge: Int?,
        platformName: String,
        messageText: Binding<String>
    ) {
        self.recipientName = recipientName
        self.turningAge = turningAge
        self.platformName = platformName
        self._messageText = messageText
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("Gemini AI Wish Writer", systemImage: "sparkles")
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundColor(.accentColor)

                Spacer()

                Button(action: { showingKeySheet = true }) {
                    Label(geminiService.hasApiKey ? "Key Set" : "Set Key", systemImage: "key.fill")
                        .font(.caption2)
                        .fontWeight(.semibold)
                }
                .buttonStyle(BorderlessButtonStyle())
            }

            if !geminiService.hasApiKey {
                Text("Add your Gemini API key to craft personalized birthday wishes or rewrite drafts with Gemini 4 Hydrogen.")
                    .font(.caption)
                    .foregroundColor(.secondary)

                Button(action: { showingKeySheet = true }) {
                    Label("Configure Gemini API Key", systemImage: "key.fill")
                        .font(.caption)
                        .fontWeight(.semibold)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(Color.accentColor.opacity(0.14))
                        .foregroundColor(.accentColor)
                        .cornerRadius(8)
                }
                .buttonStyle(BorderlessButtonStyle())
            } else {
                // Tone Selector
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(WishTone.allCases) { tone in
                            Button(action: { selectedTone = tone }) {
                                Text(tone.label)
                                    .font(.caption2)
                                    .fontWeight(selectedTone == tone ? .bold : .medium)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(selectedTone == tone ? Color.accentColor : Color(.systemGray5))
                                    .foregroundColor(selectedTone == tone ? .white : .primary)
                                    .cornerRadius(8)
                            }
                            .buttonStyle(BorderlessButtonStyle())
                        }
                    }
                }

                TextField("Optional details (e.g. best friend, loves coffee)", text: $personalNote)
                    .font(.caption)
                    .padding(8)
                    .background(Color(.systemBackground))
                    .cornerRadius(8)

                HStack(spacing: 8) {
                    Button(action: generate) {
                        HStack(spacing: 4) {
                            Image(systemName: "sparkles")
                            Text("3 AI Ideas")
                                .fontWeight(.bold)
                        }
                        .font(.caption)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(Color.accentColor)
                        .foregroundColor(.white)
                        .cornerRadius(8)
                    }
                    .buttonStyle(BorderlessButtonStyle())
                    .disabled(isLoading)

                    Button(action: rewrite) {
                        HStack(spacing: 4) {
                            Image(systemName: "wand.and.stars")
                            Text("Rewrite Draft")
                                .fontWeight(.semibold)
                        }
                        .font(.caption)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(Color(.systemGray5))
                        .foregroundColor(.primary)
                        .cornerRadius(8)
                    }
                    .buttonStyle(BorderlessButtonStyle())
                    .disabled(isLoading)
                }

                if isLoading {
                    HStack(spacing: 8) {
                        ProgressView()
                            .scaleEffect(0.8)
                        Text("Crafting with Gemini 4 Hydrogen...")
                            .font(.caption2)
                            .foregroundColor(.accentColor)
                    }
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, 2)
                }

                if let error = errorMessage {
                    Text(error)
                        .font(.caption2)
                        .foregroundColor(.red)
                }

                if !generatedWishes.isEmpty {
                    Text("Tap a suggestion to use it:")
                        .font(.caption2)
                        .fontWeight(.semibold)
                        .foregroundColor(.secondary)

                    VStack(spacing: 6) {
                        ForEach(generatedWishes, id: \.self) { wish in
                            Button(action: {
                                messageText = wish
                            }) {
                                Text(wish)
                                    .font(.caption)
                                    .foregroundColor(.primary)
                                    .multilineTextAlignment(.leading)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(8)
                                    .background(Color(.systemBackground))
                                    .cornerRadius(8)
                            }
                            .buttonStyle(BorderlessButtonStyle())
                        }
                    }
                }
            }
        }
        .padding(10)
        .background(Color.accentColor.opacity(0.08))
        .cornerRadius(12)
        .sheet(isPresented: $showingKeySheet) {
            GeminiSettingsSheet(onDismiss: { showingKeySheet = false })
        }
    }

    private func generate() {
        errorMessage = nil
        isLoading = true
        Task {
            do {
                let wishes = try await geminiService.generateWishes(
                    recipientName: recipientName,
                    turningAge: turningAge,
                    platformName: platformName,
                    tone: selectedTone,
                    personalNote: personalNote
                )
                generatedWishes = wishes
            } catch {
                errorMessage = error.localizedDescription
            }
            isLoading = false
        }
    }

    private func rewrite() {
        let draft = messageText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !draft.isEmpty else {
            errorMessage = "Type a draft message first to rewrite it."
            return
        }
        errorMessage = nil
        isLoading = true
        Task {
            do {
                let rewritten = try await geminiService.rewriteWish(
                    currentMessage: draft,
                    recipientName: recipientName,
                    turningAge: turningAge,
                    platformName: platformName,
                    tone: selectedTone,
                    personalNote: personalNote
                )
                messageText = rewritten
            } catch {
                errorMessage = error.localizedDescription
            }
            isLoading = false
        }
    }
}
