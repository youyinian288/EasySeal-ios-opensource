//
//  CustomSealView.swift
//  EasySeal
//
//  Copyright © EasySeal Contributors. Licensed under GPL-3.0.
//

import SwiftUI

struct PlaceholderSealView<S: SealType>: View {
    var seal: S

    var body: some View {
        Text(S.sealShape.rawValue)
    }
}

struct PlaceholderSealEditor<S: SealType>: View {
    @Binding var seal: S

    var body: some View {
        Text(S.sealShape.rawValue)
    }
}

typealias CustomSealView = PlaceholderSealView<CustomSeal>
typealias CustomSealEditor = PlaceholderSealEditor<CustomSeal>
typealias ImportSealView = PlaceholderSealView<ImportSeal>
typealias ImportSealEditor = PlaceholderSealEditor<ImportSeal>
