//
//  AsyncFaviconImage.swift
//  FaviconFinder
//
//  Created by timi2506 on 26/12/26.
//

import SwiftUI

struct AsyncFaviconImage<Content: View, Placeholder: View>: View {
    var url: URL?
    var configuration: FaviconFinder.Configuration = .defaultConfiguration
    let pickIcon: (([FaviconURL]) -> FaviconURL)?
    let content: ((SwiftUI.Image) -> Content)
    let placeholder: () -> Placeholder
    
    @State var image: SwiftUI.Image?
    @State var task: Task<Void, Never>?
    
    var body: some View {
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
    
    func load() async {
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
