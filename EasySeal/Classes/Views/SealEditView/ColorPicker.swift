//
//  ColorPicker.swift
//  EasySeal
//
//  Copyright © EasySeal Contributors. Licensed under GPL-3.0.
//

import SwiftUI

enum PickedColor: String,Codable, CaseIterable {
    case red, vermilion, black, blue, purple, orange, cyan, yellow, navy, green
    
    var color: Color {
        return Color(uiColor)
    }
    
    var uiColor: UIColor {
        switch self {
        case .black:
            return UIColor.black
        case .blue:
            return UIColor.blue
        case .purple:
            return UIColor.purple
        case .orange:
            return .orange
        case .vermilion:
            return UIColor(red: 0.78, green: 0.20, blue: 0.12, alpha: 1)
        case .red:
            return .red
        case .cyan:
            return .cyan
        case .yellow:
            return .yellow
        case .navy:
            return UIColor(red: 0.09, green: 0.24, blue: 0.56, alpha: 1)
        case .green:
            return UIColor(red: 0.11, green: 0.48, blue: 0.26, alpha: 1)
        }
    }
}

struct ColorPicker: View {
    @Binding var pickedColor: PickedColor
    
//    let diameter: CGFloat = 30
    func itemWidthInSize(_ size: CGSize) -> CGFloat {
        return min(size.height,size.width/CGFloat(PickedColor.allCases.count + 1))
    }
    
    var body: some View {
        GeometryReader { proxy in
            HStack {
                ForEach(PickedColor.allCases, id: \.self) { pickedColor in
                    ZStack {
                        Circle()
                            .foregroundColor(pickedColor.color)
                            .frame(width: itemWidthInSize(proxy.size),
                                   height: itemWidthInSize(proxy.size))
                            .onTapGesture {
                                self.pickedColor = pickedColor
                                print  ("\(PickedColor.allCases.firstIndex(of: pickedColor)!)")
                            }
                        Circle()
                            .foregroundColor(.white)
                            .frame(width: self.pickedColor == pickedColor ? itemWidthInSize(proxy.size) * 0.3 : 0)
                    }
                }
            }
//            .frame(height: itemWidthInSize(proxy.size)* 1.5)
        }
    }
}

struct ColorPicker_Previews: PreviewProvider {
    @State static var pickedColor: PickedColor = .red
    static var previews: some View {
        ColorPicker(pickedColor: $pickedColor)
    }
}
