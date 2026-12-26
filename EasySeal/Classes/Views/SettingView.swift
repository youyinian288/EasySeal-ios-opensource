//
//  SettingView.swift
//  EasySeal
//
//  Copyright © EasySeal Contributors. Licensed under GPL-3.0.
//

import SwiftUI
import Network
import UIKit

let appId = "1539241240"

struct SettingView: View {
    private let projectURL = URL(string: "https://github.com/youyinian288/EasySeal-ios-opensource")!
    private let issuesURL = URL(string: "https://github.com/youyinian288/EasySeal-ios-opensource/issues")!
    private let appStoreURL = URL(string: "https://apps.apple.com/app/id\(appId)")!

    #if DEBUG
    @AppStorage(SealLanguage.previewKey) private var previewLanguage = ""
    #endif

    // MARK: - State
    @State var wifiTransferIsPresented = false
    @State var shareSheetIsPresented = false

    @EnvironmentObject var manager: ESDataManager

    var body: some View {
        NavigationView {
            Form {
                #if DEBUG
                Section(header: Text(verbatim: "Debug")) {
                    Picker("Preview language".localized(), selection: $previewLanguage) {
                        Text("Follow system".localized()).tag("")
                        ForEach(SealLanguage.allCases, id: \.self) { language in
                            Text(verbatim: language.nativeName).tag(language.rawValue)
                        }
                    }
                    .pickerStyle(.menu)
                    .accessibilityIdentifier("DebugLanguage")
                }
                #endif

                Section {
                    Button(action: {
                        wifiTransferIsPresented = true
                    }, label: {
                        HStack {
                            Label("Wi-Fi Transfer".localized(), systemImage: "wifi")
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    })
                    .sheet(isPresented: $wifiTransferIsPresented) {
                        WiFiTransferView()
                            .environmentObject(manager)
                            .accentColor(Color(UIColor.appTintColor))
                    }
                }

                Section {
                    Button(action: {
                        shareSheetIsPresented = true
                    }, label: {
                        Text("Share with Friends".commonLocalize())
                    })
                    .activity(isPresented: $shareSheetIsPresented, items: [
                        "I have found a good app,try it:".commonLocalize()
                            .appending("\(XFSettingUtil.appName()) - ")
                            .appending(appStoreURL.absoluteString),
                        appStoreURL
                    ])

                    Button(action: {
                        XFSettingUtil.rateAppWithId(appId) { _ in }
                    }, label: {
                        Text("Rate us".commonLocalize())
                    })
                }

                Section(header: Text(verbatim: "Open Source")) {
                    Link(destination: projectURL) {
                        Label("Source Code (GitHub)", systemImage: "chevron.left.forwardslash.chevron.right")
                    }
                    Link(destination: issuesURL) {
                        Label("Report an Issue", systemImage: "exclamationmark.bubble")
                    }
                    Link(destination: appStoreURL) {
                        Label("App Store", systemImage: "applelogo")
                    }
                    HStack {
                        Text(verbatim: "License")
                        Spacer()
                        Text(verbatim: "GPL-3.0")
                            .foregroundColor(.secondary)
                    }
                    HStack {
                        Text(verbatim: "Version")
                        Spacer()
                        Text(verbatim: XFSettingUtil.appVersion())
                            .foregroundColor(.secondary)
                    }
                }

                Section(header: Text("Font Credits".localized())) {
                    Text("CNS11643 Shuowen Attribution".localized())
                        .font(.footnote)
                        .foregroundColor(.secondary)
                }
            }
            .modifier(PaperFormBackground())
            .navigationBarTitle(Text("Settings".commonLocalize()), displayMode: .inline)
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }
}

// MARK: - Previews
struct SettingView_Previews: PreviewProvider {
    static var previews: some View {
        SettingView()
            .environmentObject(ESDataManager.shared)
    }
}

private struct PaperFormBackground: ViewModifier {
    func body(content: Content) -> some View {
        content.scrollContentBackground(.hidden)
            .background(Color("PaperBackground").ignoresSafeArea())
    }
}

// MARK: - Local LAN Wi-Fi Transfer Server (NWListener + Built-in Web Console)

final class WiFiTransferServer: ObservableObject {
    @Published var isRunning = false
    @Published var serverURLString: String = ""
    @Published var statusText: String = ""
    @Published var transferLogs: [String] = []

    private var listener: NWListener?
    private let queue = DispatchQueue(label: "org.easyseal.app.wifiTransfer", qos: .userInitiated)
    private weak var dataManager: ESDataManager?

    func start(manager: ESDataManager) {
        stop()
        self.dataManager = manager
        guard let ip = Self.localWiFiIPAddress() else {
            DispatchQueue.main.async {
                self.isRunning = false
                self.serverURLString = ""
                self.statusText = "WiFi not connected".localized()
            }
            return
        }

        do {
            let preferredPort = NWEndpoint.Port(rawValue: 8080)
            let listener = try NWListener(using: .tcp, on: preferredPort ?? .any)
            self.listener = listener
            listener.stateUpdateHandler = { [weak self] state in
                DispatchQueue.main.async {
                    guard let self else { return }
                    switch state {
                    case .ready:
                        let port = listener.port?.rawValue ?? 8080
                        self.isRunning = true
                        self.serverURLString = "http://\(ip):\(port)"
                        self.statusText = "WiFi server ready".localized()
                    case .failed:
                        self.isRunning = false
                        self.statusText = "WiFi server failed".localized()
                    case .cancelled:
                        self.isRunning = false
                        self.statusText = ""
                    default:
                        break
                    }
                }
            }
            listener.newConnectionHandler = { [weak self] connection in
                self?.handleConnection(connection)
            }
            listener.start(queue: queue)
        } catch {
            // Fallback to ephemeral port if 8080 is occupied
            do {
                let listener = try NWListener(using: .tcp)
                self.listener = listener
                listener.stateUpdateHandler = { [weak self] state in
                    DispatchQueue.main.async {
                        guard let self else { return }
                        if case .ready = state, let port = listener.port?.rawValue {
                            self.isRunning = true
                            self.serverURLString = "http://\(ip):\(port)"
                            self.statusText = "WiFi server ready".localized()
                        }
                    }
                }
                listener.newConnectionHandler = { [weak self] connection in
                    self?.handleConnection(connection)
                }
                listener.start(queue: queue)
            } catch {
                DispatchQueue.main.async {
                    self.isRunning = false
                    self.statusText = "WiFi server failed".localized()
                }
            }
        }
    }

    func stop() {
        listener?.cancel()
        listener = nil
        DispatchQueue.main.async {
            self.isRunning = false
            self.serverURLString = ""
            self.statusText = ""
        }
    }

    private func log(_ message: String) {
        let stamp = DateFormatter.localizedString(from: Date(), dateStyle: .none, timeStyle: .medium)
        DispatchQueue.main.async {
            self.transferLogs.insert("[\(stamp)] \(message)", at: 0)
            if self.transferLogs.count > 30 {
                self.transferLogs.removeLast()
            }
        }
    }

    private func handleConnection(_ connection: NWConnection) {
        connection.start(queue: queue)
        var buffer = Data()
        let maxBodyBytes = 52 * 1024 * 1024

        func receiveChunk() {
            connection.receive(minimumIncompleteLength: 1, maximumLength: 65536) { [weak self] data, _, isComplete, error in
                guard let self else {
                    connection.cancel()
                    return
                }
                if let data, !data.isEmpty {
                    buffer.append(data)
                }
                if buffer.count > maxBodyBytes {
                    self.sendResponse(connection, status: "413 Payload Too Large", contentType: "application/json", body: Data("{\"ok\":false,\"error\":\"File too large\"}".utf8))
                    return
                }
                if let headerRange = buffer.range(of: Data("\r\n\r\n".utf8)) {
                    let headerData = buffer.subdata(in: 0..<headerRange.lowerBound)
                    let headerText = String(data: headerData, encoding: .utf8) ?? ""
                    let contentLength = Self.parseContentLength(from: headerText)
                    let bodyStart = headerRange.upperBound
                    let receivedBodyBytes = buffer.count - bodyStart
                    if receivedBodyBytes >= contentLength {
                        let body = buffer.subdata(in: bodyStart..<(bodyStart + contentLength))
                        self.routeRequest(headerText: headerText, body: body, connection: connection)
                        return
                    }
                }
                if isComplete || error != nil {
                    connection.cancel()
                    return
                }
                receiveChunk()
            }
        }
        receiveChunk()
    }

    private static func parseContentLength(from headerText: String) -> Int {
        for line in headerText.components(separatedBy: "\r\n") {
            let parts = line.split(separator: ":", maxSplits: 1)
            if parts.count == 2 && parts[0].trimmingCharacters(in: .whitespaces).lowercased() == "content-length" {
                return Int(parts[1].trimmingCharacters(in: .whitespaces)) ?? 0
            }
        }
        return 0
    }

    private func routeRequest(headerText: String, body: Data, connection: NWConnection) {
        let firstLine = headerText.components(separatedBy: "\r\n").first ?? ""
        let parts = firstLine.split(separator: " ")
        guard parts.count >= 2 else {
            sendResponse(connection, status: "400 Bad Request", contentType: "text/plain", body: Data("Bad Request".utf8))
            return
        }
        let method = String(parts[0]).uppercased()
        let rawTarget = String(parts[1])
        let components = URLComponents(string: "http://localhost" + rawTarget)
        let path = components?.path ?? "/"
        let queryName = components?.queryItems?.first(where: { $0.name == "name" })?.value ?? ""

        if method == "GET" && path == "/" {
            let html = buildWebConsoleHTML()
            sendResponse(connection, status: "200 OK", contentType: "text/html; charset=utf-8", body: Data(html.utf8))
            return
        }

        if method == "GET" && path == "/api/list" {
            DispatchQueue.main.async { [weak self] in
                guard let self, let manager = self.dataManager else {
                    connection.cancel()
                    return
                }
                let files: [[String: Any]] = manager.files.map {
                    ["id": $0.id, "name": $0.fileName]
                }
                let seals: [[String: Any]] = manager.seals.map {
                    ["id": $0.id, "name": $0.effectiveName]
                }
                let payload: [String: Any] = ["files": files, "seals": seals]
                let data = (try? JSONSerialization.data(withJSONObject: payload)) ?? Data("{}".utf8)
                self.sendResponse(connection, status: "200 OK", contentType: "application/json; charset=utf-8", body: data)
            }
            return
        }

        if method == "GET" && path.hasPrefix("/download/file/") {
            let id = String(path.dropFirst("/download/file/".count))
            DispatchQueue.main.async { [weak self] in
                guard let self, let item = self.dataManager?.files.first(where: { $0.id == id }),
                      let data = try? Data(contentsOf: item.filePath) else {
                    self?.sendResponse(connection, status: "404 Not Found", contentType: "text/plain", body: Data("Not Found".utf8))
                    return
                }
                self.log("↓ \(item.fileName)")
                self.sendResponse(connection, status: "200 OK", contentType: "application/pdf", body: data, downloadFilename: item.fileName)
            }
            return
        }

        if method == "GET" && path.hasPrefix("/download/seal/") {
            let id = String(path.dropFirst("/download/seal/".count))
            DispatchQueue.main.async { [weak self] in
                guard let self, let item = self.dataManager?.seals.first(where: { $0.id == id }),
                      let data = try? Data(contentsOf: item.filePath) else {
                    self?.sendResponse(connection, status: "404 Not Found", contentType: "text/plain", body: Data("Not Found".utf8))
                    return
                }
                let fname = item.effectiveName.hasSuffix(".png") ? item.effectiveName : "\(item.effectiveName).png"
                self.log("↓ \(fname)")
                self.sendResponse(connection, status: "200 OK", contentType: "image/png", body: data, downloadFilename: fname)
            }
            return
        }

        if method == "POST" && path == "/upload/pdf" {
            let safeName = Self.sanitizedFilename(queryName, fallback: "document.pdf", requiredExt: "pdf")
            let tmpURL = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID().uuidString)-\(safeName)")
            do {
                try body.write(to: tmpURL, options: .atomic)
            } catch {
                sendResponse(connection, status: "500 Internal Server Error", contentType: "application/json", body: Data("{\"ok\":false}".utf8))
                return
            }
            DispatchQueue.main.async { [weak self] in
                guard let self, let manager = self.dataManager else {
                    try? FileManager.default.removeItem(at: tmpURL)
                    connection.cancel()
                    return
                }
                manager.importPDF(from: tmpURL) { result in
                    try? FileManager.default.removeItem(at: tmpURL)
                    switch result {
                    case .success:
                        self.log("↑ PDF: \(safeName)")
                        self.sendResponse(connection, status: "200 OK", contentType: "application/json", body: Data("{\"ok\":true}".utf8))
                    case .failure:
                        self.sendResponse(connection, status: "400 Bad Request", contentType: "application/json", body: Data("{\"ok\":false,\"error\":\"Invalid PDF\"}".utf8))
                    }
                }
            }
            return
        }

        if method == "POST" && path == "/upload/seal" {
            guard let img = UIImage(data: body) else {
                sendResponse(connection, status: "400 Bad Request", contentType: "application/json", body: Data("{\"ok\":false,\"error\":\"Invalid image\"}".utf8))
                return
            }
            let safeName = Self.sanitizedFilename(queryName, fallback: "seal.png", requiredExt: "png")
            DispatchQueue.main.async { [weak self] in
                guard let self, let manager = self.dataManager else {
                    connection.cancel()
                    return
                }
                let importConfig = AnySeal(ImportSeal.createDemo())
                manager.createSealItemWithSealImage(img, config: importConfig) { ok in
                    if ok {
                        self.log("↑ Seal: \(safeName)")
                        self.sendResponse(connection, status: "200 OK", contentType: "application/json", body: Data("{\"ok\":true}".utf8))
                    } else {
                        self.sendResponse(connection, status: "500 Internal Server Error", contentType: "application/json", body: Data("{\"ok\":false}".utf8))
                    }
                }
            }
            return
        }

        sendResponse(connection, status: "404 Not Found", contentType: "text/plain", body: Data("Not Found".utf8))
    }

    private func sendResponse(
        _ connection: NWConnection,
        status: String,
        contentType: String,
        body: Data,
        downloadFilename: String? = nil
    ) {
        var headers = "HTTP/1.1 \(status)\r\n"
        headers += "Content-Type: \(contentType)\r\n"
        headers += "Content-Length: \(body.count)\r\n"
        if let downloadFilename {
            let encoded = downloadFilename.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? "file"
            headers += "Content-Disposition: attachment; filename=\"file\"; filename*=UTF-8''\(encoded)\r\n"
        }
        headers += "Connection: close\r\n\r\n"
        var response = Data(headers.utf8)
        response.append(body)
        connection.send(content: response, completion: .contentProcessed { _ in
            connection.cancel()
        })
    }

    private static func sanitizedFilename(_ raw: String, fallback: String, requiredExt: String) -> String {
        let base = URL(fileURLWithPath: raw).lastPathComponent
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "\\", with: "_")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if base.isEmpty { return fallback }
        if base.lowercased().hasSuffix(".\(requiredExt)") { return base }
        return "\(base).\(requiredExt)"
    }

    private static func localWiFiIPAddress() -> String? {
        var address: String?
        var ifaddr: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&ifaddr) == 0, let firstAddr = ifaddr else { return nil }
        defer { freeifaddrs(ifaddr) }

        for ptr in sequence(first: firstAddr, next: { $0.pointee.ifa_next }) {
            let flags = Int32(ptr.pointee.ifa_flags)
            let isUp = (flags & (IFF_UP | IFF_RUNNING)) == (IFF_UP | IFF_RUNNING)
            let isLoopback = (flags & IFF_LOOPBACK) == IFF_LOOPBACK
            guard isUp && !isLoopback, let addr = ptr.pointee.ifa_addr else { continue }
            if addr.pointee.sa_family == UInt8(AF_INET) {
                let name = String(cString: ptr.pointee.ifa_name)
                var host = [CChar](repeating: 0, count: Int(NI_MAXHOST))
                getnameinfo(addr, socklen_t(addr.pointee.sa_len), &host, socklen_t(host.count), nil, 0, NI_NUMERICHOST)
                let ip = String(cString: host)
                if name == "en0" {
                    return ip
                }
                if address == nil {
                    address = ip
                }
            }
        }
        return address
    }

    private func buildWebConsoleHTML() -> String {
        """
        <!doctype html>
        <html lang="zh-CN">
        <head>
          <meta charset="utf-8" />
          <meta name="viewport" content="width=device-width,initial-scale=1" />
          <title>EasySeal Wi-Fi Transfer</title>
          <style>
            body{font-family:-apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,sans-serif;background:#f5f5f7;color:#1d1d1f;margin:0;padding:24px}
            .wrap{max-width:760px;margin:0 auto}
            .card{background:#fff;border-radius:14px;padding:20px;margin-bottom:16px;box-shadow:0 2px 10px rgba(0,0,0,.05)}
            h1{font-size:22px;margin:0 0 6px;color:#b91c1c}
            h2{font-size:16px;margin:0 0 12px}
            .muted{color:#6e6e73;font-size:13px}
            .row{display:flex;gap:10px;flex-wrap:wrap;align-items:center}
            .btn{background:#b91c1c;color:#fff;border:none;border-radius:8px;padding:10px 16px;font-size:14px;cursor:pointer;text-decoration:none;display:inline-block}
            .btn.sec{background:#1f2937}
            .list{display:grid;grid-template-columns:repeat(auto-fill,minmax(200px,1fr));gap:12px}
            .item{border:1px solid #e5e7eb;border-radius:10px;padding:12px;display:flex;flex-direction:column;gap:8px;justify-content:space-between}
            .thumb{height:110px;object-fit:contain;background:#fafafa;border-radius:6px;padding:6px}
            #msg{margin-top:10px;font-size:13px;font-weight:600;color:#15803d}
          </style>
        </head>
        <body>
        <div class="wrap">
          <div class="card">
            <h1>EasySeal Wi-Fi Transfer</h1>
            <div class="muted">Upload PDFs or Stamp images from your computer, or download stamps &amp; signed PDFs from your phone over local Wi-Fi.</div>
          </div>
          <div class="card">
            <h2>Upload to Phone / 上传到手机</h2>
            <div class="row">
              <label class="btn">Upload PDF / 上传 PDF<input id="pdfIn" type="file" accept="application/pdf,.pdf" style="display:none" /></label>
              <label class="btn sec">Upload Seal Image / 上传印章图片<input id="imgIn" type="file" accept="image/*" style="display:none" /></label>
            </div>
            <div id="msg"></div>
          </div>
          <div class="card">
            <h2>PDF Files / 手机里的 PDF 文档</h2>
            <div id="files" class="list"></div>
          </div>
          <div class="card">
            <h2>My Seals / 手机里的印章</h2>
            <div id="seals" class="list"></div>
          </div>
        </div>
        <script>
        async function refresh(){
          const r = await fetch('/api/list');
          const d = await r.json();
          const fEl = document.getElementById('files');
          fEl.innerHTML = d.files.length ? d.files.map(f => `<div class="item"><div style="word-break:break-all;font-size:13px">${esc(f.name)}</div><a class="btn" href="/download/file/${encodeURIComponent(f.id)}">Download PDF</a></div>`).join('') : '<div class="muted">No PDFs yet</div>';
          const sEl = document.getElementById('seals');
          sEl.innerHTML = d.seals.length ? d.seals.map(s => `<div class="item"><img class="thumb" src="/download/seal/${encodeURIComponent(s.id)}" /><div style="font-size:13px;text-align:center">${esc(s.name)}</div><a class="btn sec" style="text-align:center" href="/download/seal/${encodeURIComponent(s.id)}">Download PNG</a></div>`).join('') : '<div class="muted">No seals yet</div>';
        }
        function esc(s){return String(s).replace(/[&<>"']/g,m=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[m]));}
        async function upload(endpoint, file){
          const msg = document.getElementById('msg');
          msg.style.color='#1d4ed8';
          msg.textContent='Uploading ' + file.name + '...';
          const res = await fetch(endpoint + '?name=' + encodeURIComponent(file.name), { method:'POST', body: file });
          const j = await res.json();
          if(j.ok){ msg.style.color='#15803d'; msg.textContent='Uploaded: ' + file.name; refresh(); }
          else { msg.style.color='#b91c1c'; msg.textContent='Failed: ' + (j.error || 'error'); }
        }
        document.getElementById('pdfIn').onchange = e => { if(e.target.files[0]) upload('/upload/pdf', e.target.files[0]); e.target.value=''; };
        document.getElementById('imgIn').onchange = e => { if(e.target.files[0]) upload('/upload/seal', e.target.files[0]); e.target.value=''; };
        refresh();
        </script>
        </body>
        </html>
        """
    }
}

struct WiFiTransferView: View {
    @EnvironmentObject var manager: ESDataManager
    @Environment(\.presentationMode) private var presentationMode
    @StateObject private var server = WiFiTransferServer()
    @State private var copied = false

    var body: some View {
        NavigationView {
            VStack(spacing: 18) {
                Image(systemName: "laptopcomputer.and.iphone")
                    .font(.system(size: 52))
                    .foregroundColor(Color(UIColor.appTintColor))
                    .padding(.top, 18)

                VStack(spacing: 12) {
                    Text("Open URL in computer browser".localized())
                        .font(.subheadline.weight(.medium))

                    if !server.serverURLString.isEmpty {
                        Text(server.serverURLString)
                            .font(.system(.title3, design: .monospaced).weight(.semibold))
                            .foregroundColor(.primary)
                            .textSelection(.enabled)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(Color.secondary.opacity(0.1))
                            .cornerRadius(8)

                        Button(action: {
                            UIPasteboard.general.string = server.serverURLString
                            copied = true
                            DispatchQueue.main.asyncAfter(deadline: .now() + 2) { copied = false }
                        }) {
                            Text(copied ? "Address copied".localized() : "Copy address".localized())
                                .font(.subheadline.weight(.semibold))
                                .foregroundColor(.white)
                                .padding(.horizontal, 22)
                                .padding(.vertical, 9)
                                .background(Color(UIColor.appTintColor))
                                .cornerRadius(8)
                        }
                    } else {
                        Text(server.statusText.isEmpty ? "Starting Wi-Fi server...".localized() : server.statusText)
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                }
                .padding()
                .frame(maxWidth: .infinity)
                .background(Color(UIColor.secondarySystemGroupedBackground))
                .cornerRadius(14)

                VStack(alignment: .leading, spacing: 6) {
                    Label("WiFi tips title".localized(), systemImage: "lightbulb.fill")
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(.orange)
                    Text("WiFi tip 1".localized()).font(.caption).foregroundColor(.secondary)
                    Text("WiFi tip 2".localized()).font(.caption).foregroundColor(.secondary)
                    Text("WiFi tip 3".localized()).font(.caption).foregroundColor(.secondary)
                }
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(UIColor.secondarySystemGroupedBackground))
                .cornerRadius(12)

                if server.isRunning {
                    Label(server.statusText, systemImage: "checkmark.circle.fill")
                        .font(.subheadline.weight(.medium))
                        .foregroundColor(.green)
                }

                if !server.transferLogs.isEmpty {
                    List(server.transferLogs, id: \.self) { log in
                        Text(log)
                            .font(.caption.monospaced())
                    }
                    .listStyle(.plain)
                    .frame(maxHeight: 160)
                    .cornerRadius(10)
                }

                Spacer()

                Button(action: {
                    if server.isRunning {
                        server.stop()
                    } else {
                        server.start(manager: manager)
                    }
                }) {
                    Text(server.isRunning ? "Stop transfer".localized() : "Start transfer".localized())
                        .font(.headline)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(server.isRunning ? Color.red : Color(UIColor.appTintColor))
                        .cornerRadius(12)
                }
            }
            .padding()
            .background(Color("PaperBackground").ignoresSafeArea())
            .navigationBarTitle(Text("Wi-Fi Transfer".localized()), displayMode: .inline)
            .navigationBarItems(leading: Button("Close".localized()) {
                server.stop()
                presentationMode.wrappedValue.dismiss()
            })
            .onAppear {
                server.start(manager: manager)
            }
            .onDisappear {
                server.stop()
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }
}
