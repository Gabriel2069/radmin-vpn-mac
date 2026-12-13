// SPDX-License-Identifier: GPL-3.0-only
import SwiftUI
import RadminCore

private let panel = Color(red: 0.085, green: 0.11, blue: 0.15)

@main
struct RadminApp: App {
    @StateObject private var model = RuntimeModel()
    @StateObject private var updates = ReleaseUpdates()
    var body: some Scene {
        WindowGroup {
            RadminWindow(model: model).frame(minWidth: 340, minHeight: 420)
                .task { await updates.checkIfDue() }
        }.defaultSize(width: 360, height: 500)
        Settings { RadminPreferences(model: model, updates: updates) }
        .commands {
            CommandGroup(replacing: .newItem) {}
            CommandMenu("Sistema") {
                Button(model.active ? "Desconectar" : "Conectar") { if model.active { model.disconnect() } else { model.connect() } }
                Divider()
                SettingsLink { Text("Ajustes…") }
                Button("Buscar atualizações…") { Task { await updates.check() } }
                if updates.available { Button("Nova versão disponível…") { updates.openReleases() } }
            }
            CommandMenu("Rede") {
                Button("Criar rede…") { model.showCreateNetwork = true }.keyboardShortcut("n").disabled(!model.serverConnected)
                Button("Entrar em uma rede…") { model.showJoinNetwork = true }.keyboardShortcut("j").disabled(!model.serverConnected)
                Button("Tentar conexões novamente") { model.retryPeers() }.disabled(!model.serverConnected)
            }
        }
    }
}
