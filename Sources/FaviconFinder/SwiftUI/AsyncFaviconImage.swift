//
//  AsyncFaviconImage.swift
//  FaviconFinder
//
//  Created by timi2506 on 26/12/26.
//

import SwiftUI

public struct AsyncFaviconImage<Content: View, Placeholder: View>: View {
    public init(url: URL? = nil, configuration: FaviconFinder.Configuration, pickIcon: (([FaviconURL]) -> FaviconURL)?, content: @escaping (SwiftUI.Image) -> Content, placeholder: @escaping () -> Placeholder) {
        self.url = url
        self.configuration = configuration
        self.pickIcon = pickIcon
        self.content = content
        self.placeholder = placeholder
        self.image = image
        self.task = task
    }
    public var url: URL?
    public var configuration: FaviconFinder.Configuration = .defaultConfiguration
    public let pickIcon: (([FaviconURL]) -> FaviconURL)?
    public let content: ((SwiftUI.Image) -> Content)
    public let placeholder: () -> Placeholder
    
    @State var image: SwiftUI.Image?
    @State var task: Task<Void, Never>?
    
    public var body: some View {
        Group {
            if let image {
                content(image)
            } else {
                placeholder()
                    .onAppear {
                        task?.cancel()
                        task = nil
                        task = Task {
                            await load()
                        }
                    }
            }
        }
        #if os(visionOS)
        .onChange(of: url) { _, _ in
            task?.cancel()
            task = nil
            task = Task {
                await load()
            }
        }
        #else
        .onChange(of: url) { _ in
            task?.cancel()
            task = nil
            task = Task {
                await load()
            }
        }
        #endif
    }
    
    private func load() async {
        guard let url else {
            image = nil
            return
        }
        let finder = FaviconFinder(url: url, configuration: configuration)
        do {
            let urls = try await finder.fetchFaviconURLs()
            let finalURL: FaviconURL!
            if let pickIcon {
                finalURL = pickIcon(urls)
            } else {
                finalURL = try await urls.largest()
            }
            let finalIcon = try await finalURL.download()
            image = .init(from: finalIcon)
        } catch {
            image = nil
        }
    }
}

fileprivate extension SwiftUI.Image {
    init?(from favicon: Favicon) {
        if let image = favicon.image?.image {
            #if os(macOS)
            self.init(nsImage: image)
            #elseif os(iOS) || os(tvOS) || os(watchOS) || os(visionOS)
            self.init(uiImage: image)
            #else
        // Add more cases here if new platforms are ever supported
            return nil
            #endif
        } else {
            return nil
        }
    }
}
