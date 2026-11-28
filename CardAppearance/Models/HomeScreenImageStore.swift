//
//  HomeScreenImageStore.swift
//  CardAppearance
//

import UIKit

/// Loads the home screen screenshot the user picked, falling back to the bundled sample.
enum HomeScreenImageStore {
    private static var fileURL: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("HomeScreen.png")
    }
    
    static var hasCustomImage: Bool {
        FileManager.default.fileExists(atPath: fileURL.path)
    }
    
    static func load() -> UIImage? {
        if let data = try? Data(contentsOf: fileURL), let image = UIImage(data: data) {
            return image
        }
        return UIImage(named: "HomeScreenSample")
    }
    
    static func save(_ image: UIImage) {
        try? image.pngData()?.write(to: fileURL, options: .atomic)
    }
}
