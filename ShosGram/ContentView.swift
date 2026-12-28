import SwiftUI

struct ShosGramRootView: View {
    @State private var selectedTab = 0
    @State private var search = ""

    private let chats = [
        ChatRow(name: "ShosGram News", preview: "Новые обновления клиента", time: "12:42", color: .purple, unread: 3),
        ChatRow(name: "ShosGram", preview: "Добро пожаловать в ShosGram", time: "11:18", color: .blue, unread: 0),
        ChatRow(name: "Избранное", preview: "Сохранённые сообщения", time: "Вчера", color: .orange, unread: 0)
    ]

    var body: some View {
        TabView(selection: $selectedTab) {
            NavigationStack {
                List {
                    Section {
                        ForEach(chats.filter { search.isEmpty || $0.name.localizedCaseInsensitiveContains(search) }) { chat in
                            HStack(spacing: 12) {
                                Circle()
                                    .fill(chat.color.gradient)
                                    .frame(width: 48, height: 48)
                                    .overlay(Text(String(chat.name.prefix(1))).font(.headline).foregroundStyle(.white))
                                VStack(alignment: .leading, spacing: 4) {
                                    HStack {
                                        Text(chat.name).font(.headline)
                                        Spacer()
                                        Text(chat.time).font(.caption).foregroundStyle(.secondary)
                                    }
                                    HStack {
                                        Text(chat.preview).font(.subheadline).foregroundStyle(.secondary).lineLimit(1)
                                        Spacer()
                                        if chat.unread > 0 {
                                            Text("\(chat.unread)").font(.caption2.bold()).foregroundStyle(.white).padding(6).background(.blue, in: Circle())
                                        }
                                    }
                                }
                            }
                            .padding(.vertical, 4)
                        }
                    } header: {
                        Text("Чаты")
                    }
                }
                .navigationTitle("ShosGram")
                .searchable(text: $search, prompt: "Поиск")
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button { } label: { Image(systemName: "square.and.pencil") }
                    }
                }
            }
            .tabItem { Label("Чаты", systemImage: "bubble.left.and.bubble.right.fill") }
            .tag(0)

            NavigationStack {
                List {
                    Section("Возможности") {
                        Label("Подписанные бейджи", systemImage: "checkmark.seal.fill").foregroundStyle(.purple)
                        Label("Синхронизация каналов", systemImage: "arrow.triangle.2.circlepath").foregroundStyle(.blue)
                        Label("Локальные настройки", systemImage: "slider.horizontal.3").foregroundStyle(.orange)
                    }
                    Section("О клиенте") {
                        LabeledContent("Версия", value: "1.0.0")
                        LabeledContent("Платформа", value: "iOS 17+")
                        LabeledContent("Bundle ID", value: "com.voody139.shosgram")
                    }
                }
                .navigationTitle("Настройки")
            }
            .tabItem { Label("Настройки", systemImage: "gearshape.fill") }
            .tag(1)
        }
        .tint(.blue)
    }
}

private struct ChatRow: Identifiable {
    let id = UUID()
    let name: String
    let preview: String
    let time: String
    let color: Color
    let unread: Int
}
