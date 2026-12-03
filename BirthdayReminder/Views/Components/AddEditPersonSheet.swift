import SwiftUI

public struct AddEditPersonSheet: View {
    public let initialPerson: Person?
    public let onSave: (Person) -> Void
    public let onDismiss: () -> Void

    @State private var name: String
    @State private var birthdayDate: Date
    @State private var includesBirthYear: Bool
    @State private var birthYear: Int?
    @State private var reminderTime: Date
    @State private var socialPlatform: SocialPlatform
    @State private var phoneNumber: String
    @State private var customMessage: String
    @State private var errorMessage: String? = nil

    private let templates: [(label: String, text: String)] = [
        ("🎉 Classic", "Happy Birthday! Wishing you a fantastic day filled with joy, health, and success! 🎉🎂"),
        ("😂 Funny", "Happy Birthday! You're not getting older, you're just leveling up! 🎮 Cheers to another great year!"),
        ("💖 Heartfelt", "Happy Birthday! So grateful to have you in my life. Wishing you endless happiness, love, and laughter! ❤️"),
        ("✨ Short", "Happy Birthday! Have an amazing celebration today! 🥳🎈")
    ]

    public init(
        initialPerson: Person?,
        onSave: @escaping (Person) -> Void,
        onDismiss: @escaping () -> Void
    ) {
        self.initialPerson = initialPerson
        self.onSave = onSave
        self.onDismiss = onDismiss

        _name = State(initialValue: initialPerson?.name ?? "")
        _socialPlatform = State(initialValue: initialPerson?.socialPlatform ?? .whatsapp)
        _phoneNumber = State(initialValue: initialPerson?.phoneNumber ?? "")
        _customMessage = State(initialValue: initialPerson?.customMessage ?? "Happy Birthday! Wishing you a fantastic day filled with joy, health, and success! 🎉🎂")

        let calendar = Calendar.current
        var bdayComp = DateComponents()
        bdayComp.year = initialPerson?.birthYear ?? calendar.component(.year, from: Date())
        bdayComp.month = initialPerson?.birthMonth ?? calendar.component(.month, from: Date())
        bdayComp.day = initialPerson?.birthDay ?? calendar.component(.day, from: Date())
        _birthdayDate = State(initialValue: calendar.date(from: bdayComp) ?? Date())
        _includesBirthYear = State(initialValue: initialPerson?.birthYear != nil)
        _birthYear = State(initialValue: initialPerson?.birthYear)

        var timeComp = DateComponents()
        timeComp.hour = initialPerson?.reminderHour ?? 9
        timeComp.minute = initialPerson?.reminderMinute ?? 0
        _reminderTime = State(initialValue: calendar.date(from: timeComp) ?? Date())
    }

    public var body: some View {
        NavigationStack {
            Form {
                Section(header: Text("Contact Info")) {
                    HStack {
                        TextField("Full Name", text: $name)
                        if socialPlatform != .instagram {
                            Button(action: pickContact) {
                                HStack(spacing: 4) {
                                    Image(systemName: "person.crop.circle.badge.plus")
                                        .font(.subheadline)
                                    Text("Contacts")
                                        .font(.caption)
                                        .fontWeight(.semibold)
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(Color.accentColor.opacity(0.12))
                                .foregroundColor(.accentColor)
                                .cornerRadius(8)
                            }
                            .buttonStyle(BorderlessButtonStyle())
                        }
                    }

                    Picker("Platform", selection: $socialPlatform) {
                        ForEach(SocialPlatform.allCases) { platform in
                            Label(platform.displayName, systemImage: platform.iconName)
                                .tag(platform)
                        }
                    }

                    HStack {
                        let placeholderText: String = {
                            switch socialPlatform {
                            case .whatsapp, .sms:
                                return "Phone Number (with Country Code)"
                            case .telegram:
                                return "Telegram Handle (@username) or Phone"
                            case .instagram:
                                return "Instagram Handle (@username)"
                            }
                        }()

                        TextField(placeholderText, text: $phoneNumber)
                            .keyboardType(socialPlatform == .whatsapp || socialPlatform == .sms ? .phonePad : .default)

                        if socialPlatform != .instagram {
                            Button(action: pickContact) {
                                Image(systemName: "magnifyingglass")
                                    .foregroundColor(.accentColor)
                            }
                            .buttonStyle(BorderlessButtonStyle())
                        }
                    }
                }

                Section(header: Text("Birthday Date")) {
                    DatePicker(
                        "Date of Birth",
                        selection: $birthdayDate,
                        displayedComponents: .date
                    )
                    .datePickerStyle(.compact)

                    Toggle("Include Birth Year (Calculate Age)", isOn: $includesBirthYear)
                }

                Section(header: Text("Reminder & Send Time")) {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            Button(action: {
                                var comp = DateComponents()
                                comp.hour = 0
                                comp.minute = 0
                                reminderTime = Calendar.current.date(from: comp) ?? reminderTime
                            }) {
                                Text("🌙 Midnight (12:00 AM)")
                                    .font(.caption)
                                    .fontWeight(.bold)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(isMidnight ? Color.purple.opacity(0.2) : Color(.systemGray5))
                                    .foregroundColor(isMidnight ? .purple : .primary)
                                    .cornerRadius(8)
                            }
                            .buttonStyle(BorderlessButtonStyle())

                            Button(action: {
                                var comp = DateComponents()
                                comp.hour = 9
                                comp.minute = 0
                                reminderTime = Calendar.current.date(from: comp) ?? reminderTime
                            }) {
                                Text("🌅 Morning (9:00 AM)")
                                    .font(.caption)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(Color(.systemGray5))
                                    .foregroundColor(.primary)
                                    .cornerRadius(8)
                            }
                            .buttonStyle(BorderlessButtonStyle())

                            Button(action: {
                                var comp = DateComponents()
                                comp.hour = 12
                                comp.minute = 0
                                reminderTime = Calendar.current.date(from: comp) ?? reminderTime
                            }) {
                                Text("☀️ Noon (12:00 PM)")
                                    .font(.caption)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(Color(.systemGray5))
                                    .foregroundColor(.primary)
                                    .cornerRadius(8)
                            }
                            .buttonStyle(BorderlessButtonStyle())
                        }
                    }

                    DatePicker(
                        "Exact Time",
                        selection: $reminderTime,
                        displayedComponents: .hourAndMinute
                    )
                    .datePickerStyle(.compact)

                    HStack(spacing: 6) {
                        Image(systemName: timeDescriptionIcon)
                            .foregroundColor(timeDescriptionColor)
                        Text(timeDescriptionText)
                            .font(.caption)
                            .fontWeight(isMidnight ? .semibold : .regular)
                            .foregroundColor(timeDescriptionColor)
                    }
                }

                Section(header: Text("Personalized Birthday Wish")) {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(templates, id: \.label) { template in
                                Button(action: {
                                    customMessage = template.text
                                }) {
                                    Text(template.label)
                                        .font(.caption)
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 5)
                                        .background(Color(.systemGray5))
                                        .foregroundColor(.primary)
                                        .cornerRadius(8)
                                }
                            }
                        }
                    }

                    TextEditor(text: $customMessage)
                        .frame(minHeight: 100)

                    GeminiWishAssistantView(
                        recipientName: name,
                        turningAge: computedTurningAge,
                        platformName: socialPlatform.displayName,
                        messageText: $customMessage
                    )
                }

                if let error = errorMessage {
                    Section {
                        Text(error)
                            .foregroundColor(.red)
                            .font(.caption)
                    }
                }
            }
            .navigationTitle(initialPerson == nil ? "Add Birthday" : "Edit Birthday")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", action: onDismiss)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                }
            }
        }
    }

    private func pickContact() {
        ContactPickerLauncher.shared.present { pickedName, pickedPhone, pickedBirthday in
            if !pickedName.isEmpty {
                name = pickedName
            }
            if !pickedPhone.isEmpty {
                phoneNumber = pickedPhone
            }
            if let bday = pickedBirthday, let month = bday.month, let day = bday.day {
                var comp = DateComponents()
                comp.month = month
                comp.day = day
                comp.year = bday.year ?? Calendar.current.component(.year, from: Date())
                if let bDate = Calendar.current.date(from: comp) {
                    birthdayDate = bDate
                    if bday.year != nil {
                        includesBirthYear = true
                        birthYear = bday.year
                    }
                }
            }
        }
    }

    private func save() {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedPhone = phoneNumber.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedMsg = customMessage.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !trimmedName.isEmpty else {
            errorMessage = "Please enter the person's name."
            return
        }
        guard !trimmedPhone.isEmpty else {
            errorMessage = "Please enter their phone number or Telegram handle."
            return
        }
        guard !trimmedMsg.isEmpty else {
            errorMessage = "Please enter a birthday wish message."
            return
        }

        let calendar = Calendar.current
        let month = calendar.component(.month, from: birthdayDate)
        let day = calendar.component(.day, from: birthdayDate)
        let year = includesBirthYear ? calendar.component(.year, from: birthdayDate) : nil

        let hour = calendar.component(.hour, from: reminderTime)
        let minute = calendar.component(.minute, from: reminderTime)

        var personToSave = initialPerson ?? Person()
        personToSave.name = trimmedName
        personToSave.birthMonth = month
        personToSave.birthDay = day
        personToSave.birthYear = year
        personToSave.reminderHour = hour
        personToSave.reminderMinute = minute
        personToSave.socialPlatform = socialPlatform
        personToSave.phoneNumber = trimmedPhone
        personToSave.customMessage = trimmedMsg

        onSave(personToSave)
    }

    private var computedTurningAge: Int? {
        guard includesBirthYear else { return nil }
        let calendar = Calendar.current
        let bYear = calendar.component(.year, from: birthdayDate)
        let month = calendar.component(.month, from: birthdayDate)
        let day = calendar.component(.day, from: birthdayDate)
        let currentYear = calendar.component(.year, from: Date())
        var comp = DateComponents()
        comp.year = currentYear
        comp.month = month
        comp.day = day
        let today = calendar.startOfDay(for: Date())
        let targetYear = (calendar.date(from: comp) ?? today) < today ? currentYear + 1 : currentYear
        let age = targetYear - bYear
        return age >= 0 ? age : nil
    }

    private var reminderHourComponent: Int {
        Calendar.current.component(.hour, from: reminderTime)
    }

    private var isMidnight: Bool {
        reminderHourComponent == 0 && Calendar.current.component(.minute, from: reminderTime) == 0
    }

    private var timeDescriptionText: String {
        let hour = reminderHourComponent
        if hour == 0 {
            return "🌙 12:00 AM Midnight — Fires right at 12:00 when the date changes!"
        } else if hour == 12 {
            return "☀️ 12:00 PM Noon — Midday / Lunchtime"
        } else if hour < 12 {
            return "🌅 Morning reminder"
        } else {
            return "🌆 Afternoon / Evening reminder"
        }
    }

    private var timeDescriptionIcon: String {
        let hour = reminderHourComponent
        if hour == 0 { return "moon.stars.fill" }
        else if hour == 12 { return "sun.max.fill" }
        else if hour < 12 { return "sunrise.fill" }
        else { return "sunset.fill" }
    }

    private var timeDescriptionColor: Color {
        let hour = reminderHourComponent
        if hour == 0 { return .purple }
        else if hour == 12 { return .orange }
        else { return .secondary }
    }
}
