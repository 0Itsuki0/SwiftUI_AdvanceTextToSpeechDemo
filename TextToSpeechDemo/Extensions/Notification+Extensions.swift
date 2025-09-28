//
//  Notification.swift
//  TextToSpeechDemo
//
//  Created by Itsuki on 2025/09/28.
//

import SwiftUI
import Combine

extension Notification.Name {
    var publisher: NotificationCenter.Publisher {
        return NotificationCenter.default.publisher(for: self)
    }
}
