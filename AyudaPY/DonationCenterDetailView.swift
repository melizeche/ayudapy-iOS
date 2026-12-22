import SwiftUI
import UIKit

struct DonationCenterDetailView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @State private var showingPhoneOptions = false
    @State private var showingContactError = false
    @State private var contactErrorMessage: LocalizedStringKey = ""
    let center: DonationCenter

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                HStack {
                    Label("Centro de donaciones", systemImage: "gift.fill")
                        .font(.headline)
                        .foregroundColor(.purple)
                    Spacer()
                    Button("Cerrar") { dismiss() }
                }

                Text(center.properties.name)
                    .font(.title2.bold())
                detail("Dirección", value: center.properties.address)
                detail("Reciben", value: center.properties.description)
                detail("Horario", value: center.properties.schedule)
                detail("Contacto", value: center.properties.contactName)
                if let phone = center.properties.phone,
                   !phone.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Teléfono").font(.headline)
                        Button(phone) { showingPhoneOptions = true }
                            .confirmationDialog(
                                "Contactar con \(center.properties.contactName?.isEmpty == false ? center.properties.contactName ?? center.properties.name : center.properties.name)",
                                isPresented: $showingPhoneOptions,
                                titleVisibility: .visible
                            ) {
                                Button("Llamar") { openPhoneURL(scheme: "tel", phone: phone) }
                                Button("Enviar un SMS") { openPhoneURL(scheme: "sms", phone: phone) }
                                Button("WhatsApp") { openWhatsApp(phone: phone) }
                                Button("Cancelar", role: .cancel) {}
                            } message: {
                                Text("Seleccione una opción")
                            }
                    }
                }

                if let coordinate = center.coordinate,
                   let url = URL(string: "https://maps.apple.com/?daddr=\(coordinate.latitude),\(coordinate.longitude)") {
                    Link(destination: url) {
                        Label("Cómo llegar", systemImage: "map")
                    }
                }
                if let source = center.properties.sourceURL,
                   let url = URL(string: source),
                   ["https", "http"].contains(url.scheme?.lowercased() ?? "") {
                    Link(destination: url) {
                        Label("Más información", systemImage: "safari")
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(24)
        }
        .alert("No se pudo abrir la aplicación", isPresented: $showingContactError) {
            Button("Copiar número") {
                UIPasteboard.general.string = center.properties.phone
            }
            Button("Aceptar", role: .cancel) {}
        } message: {
            Text(contactErrorMessage)
        }
    }

    private func openPhoneURL(scheme: String, phone: String) {
        let number = phone.filter { $0.isASCII && $0.isNumber || $0 == "+" }
        guard !number.isEmpty, let url = URL(string: "\(scheme):\(number)") else { return }
        openURL(url) { accepted in
            guard !accepted else { return }
            #if targetEnvironment(simulator)
            contactErrorMessage = "El simulador no permite realizar llamadas ni enviar SMS. Prueba esta opción en un iPhone."
            #else
            contactErrorMessage = scheme == "tel"
                ? "No se pudo abrir una aplicación para llamar. Puedes copiar el número y llamar manualmente."
                : "No se pudo abrir una aplicación para enviar SMS. Puedes copiar el número y abrir Mensajes."
            #endif
            showingContactError = true
        }
    }

    private func openWhatsApp(phone: String) {
        var number = phone.filter { $0.isASCII && $0.isNumber }
        guard !number.isEmpty else { return }
        // Convert Paraguayan local numbers to international format for WhatsApp.
        if number.hasPrefix("00") {
            number = String(number.dropFirst(2))
        } else if !phone.trimmingCharacters(in: .whitespaces).hasPrefix("+"),
                  !number.hasPrefix("595") {
            number = "595" + number.drop(while: { $0 == "0" })
        }
        var components = URLComponents()
        components.scheme = "https"
        components.host = "wa.me"
        components.path = "/\(number)"
        components.queryItems = [
            URLQueryItem(name: "text", value: "Hola, te escribo por el centro de donaciones \(center.properties.name) que vi en AyudaPY.")
        ]
        guard let url = components.url else { return }
        openURL(url) { accepted in
            guard !accepted else { return }
            contactErrorMessage = "No se pudo abrir WhatsApp ni el navegador. Puedes copiar el número e intentar de nuevo."
            showingContactError = true
        }
    }

    @ViewBuilder
    private func detail(_ title: LocalizedStringKey, value: String?) -> some View {
        if let value = value, !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.headline)
                Text(value).textSelection(.enabled)
            }
        }
    }
}
