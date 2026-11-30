//
//  ContentView.swift
//  swipy-keyboard-ios
//
//  Created by Eva Chlpikova on 30.11.2026.
//

import SwiftUI

struct ContentView: View {
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: "globe")
                .imageScale(.large)
                .foregroundStyle(.tint)
                .accessibilityHidden(true)
            Text(.appPlaceholderTitle)
        }
        .padding()
    }
}

#Preview {
    ContentView()
}
