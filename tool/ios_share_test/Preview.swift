import ImageIO
import SwiftUI
import UniformTypeIdentifiers

@objc(SharePreviewController)
final class SharePreviewController: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        guard let context = extensionContext else { return }
        let items = context.inputItems.compactMap { $0 as? NSExtensionItem }
        let providers = items.flatMap { $0.attachments ?? [] }
        let preview = ReceivedItems(providers: providers) { [weak context] confirmed in
            if confirmed {
                context?.completeRequest(returningItems: nil)
            } else {
                context?.cancelRequest(withError: CocoaError(.userCancelled))
            }
        }
        let host = UIHostingController(rootView: preview)
        addChild(host)
        host.view.frame = view.bounds
        host.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(host.view)
        host.didMove(toParent: self)
    }
}

private struct ReceivedItems: View {
    let providers: [NSItemProvider]
    let finish: (Bool) -> Void

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    let images = providers.allSatisfy { $0.hasItemConformingToTypeIdentifier(UTType.image.identifier) }
                    Text(images && !providers.isEmpty ? "사진 \(providers.count)장" : "받은 항목 \(providers.count)개")
                        .font(.title.bold())
                    Label("이 화면에서만 확인해요. 저장하거나 전송하지 않아요.", systemImage: "lock")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    let compact = images && providers.count > 1
                    let column = compact ? GridItem(.adaptive(minimum: 140), spacing: 12) : GridItem(.flexible())
                    LazyVGrid(columns: [column], alignment: .leading, spacing: 18) {
                        ForEach(providers.indices, id: \.self) { index in
                            Attachment(provider: providers[index], number: index + 1, compact: compact)
                        }
                    }
                }
                .padding(20)
            }
            .navigationTitle("공유 테스트")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("취소") { finish(false) }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("완료") { finish(true) }
                }
            }
        }
    }
}

private struct Attachment: View {
    enum Preview {
        case loading
        case photo(UIImage, String)
        case text(String)
        case failed
    }

    let provider: NSItemProvider
    let number: Int
    let compact: Bool
    @State private var preview: Preview = .loading

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            switch preview {
            case .loading:
                ProgressView().frame(maxWidth: .infinity, minHeight: 120)
            case .photo(let image, let detail):
                if compact {
                    NavigationLink {
                        Attachment(provider: provider, number: number, compact: false)
                            .padding()
                            .navigationTitle("\(number)번째 사진")
                    } label: {
                        Color.clear.aspectRatio(1, contentMode: .fit)
                            .overlay { Image(uiImage: image).resizable().scaledToFill() }
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(number)번째 사진 크게 보기")
                } else {
                    Image(uiImage: image).resizable().scaledToFit()
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                }
                Text("\(number)  ·  \(detail)")
                    .font(.caption.monospacedDigit()).foregroundStyle(.secondary)
            case .text(let text):
                Text(verbatim: text).frame(maxWidth: .infinity, alignment: .leading)
            case .failed:
                Label("\(number)번째 항목을 열 수 없어요.", systemImage: "exclamationmark.triangle")
                    .font(.subheadline).foregroundStyle(.orange)
            }
        }
        .task {
            let value = await load()
            if !Task.isCancelled { preview = value }
        }
        .onDisappear { preview = .loading }
    }

    private func load() async -> Preview {
        let pixels = compact ? 480 : 1600
        return await withCheckedContinuation { continuation in
            if provider.hasItemConformingToTypeIdentifier(UTType.image.identifier) {
                // Decode before iOS releases the temporary URL. Keep only a bounded preview.
                provider.loadFileRepresentation(forTypeIdentifier: UTType.image.identifier) { url, _ in
                    guard let url, let source = CGImageSourceCreateWithURL(url as CFURL, nil) else {
                        continuation.resume(returning: .failed)
                        return
                    }
                    let options: [CFString: Any] = [
                        kCGImageSourceCreateThumbnailFromImageAlways: true,
                        kCGImageSourceCreateThumbnailWithTransform: true,
                        kCGImageSourceThumbnailMaxPixelSize: pixels,
                    ]
                    guard let thumbnail = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary),
                        let info = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
                        let width = info[kCGImagePropertyPixelWidth] as? Int,
                        let height = info[kCGImagePropertyPixelHeight] as? Int
                    else {
                        continuation.resume(returning: .failed)
                        return
                    }
                    let type =
                        CGImageSourceGetType(source).flatMap { UTType($0 as String)?.preferredFilenameExtension }
                        ?? "image"
                    let detail = "\(type.uppercased())  \(width) × \(height)"
                    continuation.resume(returning: .photo(UIImage(cgImage: thumbnail), detail))
                }
            } else {
                let isText = provider.hasItemConformingToTypeIdentifier(UTType.text.identifier)
                let type = isText ? UTType.text : UTType.url
                provider.loadItem(forTypeIdentifier: type.identifier) { value, _ in
                    if let text = value as? String {
                        continuation.resume(returning: .text(text))
                    } else if let url = value as? URL, !url.isFileURL {
                        continuation.resume(returning: .text(url.absoluteString))
                    } else {
                        continuation.resume(returning: .failed)
                    }
                }
            }
        }
    }
}
