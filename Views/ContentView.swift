//
//  ContentView.swift
//  Carbometer
//
//  Created by Raid Khan on 1/27/26.
//

import SwiftUI

struct ContentView: View {
    var body: some View {
        VStack(spacing: 12) {
            Text("Carbometer")
                .font(.largeTitle)
                .bold()

            Text("Ready")
                .foregroundStyle(.secondary)
        }
        .padding()
    }
}

#Preview {
    ContentView()
}

