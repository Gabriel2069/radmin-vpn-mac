// SPDX-License-Identifier: GPL-3.0-only
import SwiftUI

struct RadminPreferences: View {
    @ObservedObject var model: RuntimeModel
    @ObservedObject var updates: ReleaseUpdates
    @AppStorage("automaticReleaseChecks") private var automaticReleaseChecks = true
    @AppStorage("localDiagnostics") private var localDiagnostics = false
    @AppStorage("appearance") private var appearance = RadminAppearance.dark.rawValue
    @State private var section = 0
    var body: some View {
        HStack(spacing: 0) {
            VStack(spacing: 4) {
                item("Aparência", image: "paintpalette", index: 0)
                item("Conexão", image: "server.rack", index: 1)
                item("Atualizações", image: "arrow.triangle.2.circlepath", index: 3)
                item("Privacidade", image: "shield", index: 4)
                item("Sobre", image: "info.circle", index: 2)
                Spacer()
            }.padding(10).frame(width: 175).background(.quaternary.opacity(0.35))
            Divider()
            VStack(alignment: .leading, spacing: 18) {
                switch section {
                case 0:
                    Text("Escolha a aparência").font(.headline)
                    Picker("Aparência", selection: $appearance) {
                        ForEach(RadminAppearance.allCases, id: \.rawValue) { Text($0.title).tag($0.rawValue) }
                    }.pickerStyle(.radioGroup).labelsHidden()
                case 1:
                    Text("Configurações de conexão").font(.headline)
                    LabeledContent("Dispositivo", value: model.deviceName)
                    Toggle("Usar apenas retransmissão", isOn: $model.forceRelay).disabled(model.active)
                    Text(model.active ? "Para alterar o modo de conexão, desconecte a VPN primeiro." : "A retransmissão encaminha o tráfego pelo servidor quando a conexão direta não está disponível.")
                        .font(.system(size: 11)).foregroundStyle(.secondary)
                    Divider()
                    Text(model.bridgeServiceInstalled ? "Serviço do adaptador instalado" : "Adaptador sem solicitar novamente a senha de administrador").font(.system(size: 12, weight: .medium))
                    Button(model.bridgeServiceInstalled ? "Atualizar serviço do adaptador…" : "Instalar serviço uma vez…") { model.installBridgeService() }
                        .disabled(model.active || model.bridgeInstallPending)
                    Text(model.bridgeInstallMessage.isEmpty ? "A instalação requer uma autorização de administrador. As reconexões usam o serviço do sistema." : model.bridgeInstallMessage)
                        .font(.system(size: 11)).foregroundStyle(.secondary).textSelection(.enabled)
                    Divider()
                    Text("Idioma da interface: português (Brasil)").font(.system(size: 12))
                    Text("Servidor proxy não é compatível com esta versão.")
                        .font(.system(size: 11)).foregroundStyle(.secondary)
                case 3:
                    Text("Atualizações").font(.headline)
                    Toggle("Buscar atualizações automaticamente", isOn: $automaticReleaseChecks)
                    Text("Consulta apenas as versões publicadas no seu fork, sem enviar credenciais da VPN. A instalação automática depende de uma assinatura persistente verificada.").font(.system(size: 11)).foregroundStyle(.secondary)
                    Text(updates.status).font(.system(size: 12)).textSelection(.enabled)
                    Button("Buscar agora") { Task { await updates.check() } }.disabled(updates.checking)
                    if updates.available { Button("Abrir versão disponível") { updates.openReleases() } }
                case 4:
                    Text("Privacidade e desempenho").font(.headline)
                    Toggle("Gravar diagnósticos locais", isOn: $localDiagnostics).disabled(model.active)
                    Text("Desativado por padrão. Quando ativado, grava métricas locais limitadas para auxiliar na solução de problemas. A alteração vale para a próxima conexão.").font(.system(size: 11)).foregroundStyle(.secondary)
                    Text("As credenciais da VPN permanecem no Chaves do macOS em condições normais. Os diagnósticos não são enviados a servidores externos.").font(.system(size: 11)).foregroundStyle(.secondary)
                default:
                    Text("Radmin VPN para macOS").font(.headline)
                    Text("Versão \(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0.3.6") · SwiftUI · OpenRad 2.0.1")
                    Text("Cliente independente e compatível. Sem vínculo com a Famatech. Conexão nativa, sem Wine ou componentes do Windows.")
                        .font(.system(size: 12)).foregroundStyle(.secondary)
                    Link("Motor OpenRad original", destination: URL(string: "https://github.com/gringoestrangeiro/openrad")!)
                    Text("Licenças: GPL-3.0 e MIT. Os avisos completos das dependências estão na pasta Resources do aplicativo.")
                        .font(.system(size: 11)).foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
            }.padding(24).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }.frame(width: 510, height: 420).navigationTitle("Ajustes")
            .preferredColorScheme(RadminAppearance(rawValue: appearance)?.scheme).tint(RadminColors.teal)
    }
    private func item(_ title: String, image: String, index: Int) -> some View {
        Button { section = index } label: {
            HStack(spacing: 8) {
                Image(systemName: image).font(.system(size: 15)).frame(width: 20).foregroundStyle(RadminColors.teal)
                Text(title).font(.system(size: 12)).lineLimit(1).fixedSize(horizontal: true, vertical: false)
                Spacer(minLength: 0)
            }.padding(.horizontal, 8).frame(height: 34).contentShape(Rectangle())
                .background(section == index ? Color.accentColor.opacity(0.2) : .clear, in: RoundedRectangle(cornerRadius: 6))
        }.buttonStyle(.plain)
    }
}
