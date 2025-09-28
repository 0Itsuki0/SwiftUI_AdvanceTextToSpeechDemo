//
//  URL+Extensions.swift
//  TextToSpeechDemo
//
//  Created by Itsuki on 2025/09/28.
//

import Foundation

extension URL {
    var fileExists: Bool {
        return FileManager.default.fileExists(atPath: self.path())
    }
}
