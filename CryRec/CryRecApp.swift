//
//  CryRecApp.swift
//  CryRec
//
//  Updated: wrap StartScreen in NavigationStack and inject LocationManager
//

import SwiftUI

@main
struct CryRecApp: App {
    @StateObject private var loc = LocationManager()
    @StateObject private var store = RecordStore()

    var body: some Scene {
        WindowGroup {
            NavigationStack {
                StartScreen()
            }
            .environmentObject(loc)
            .environmentObject(store)
        }
    }
}

