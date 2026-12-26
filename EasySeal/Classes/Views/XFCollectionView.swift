//
//  XFCollectionView.swift
//  EasySeal
//
//  Copyright © EasySeal Contributors. Licensed under GPL-3.0.
//

import SwiftUI
import ASCollectionView

extension ASCollectionLayout {
    static func adaptiveGrid(
        minItemWidth: CGFloat,
        minColumns: Int = 2,
        maxColumns: Int = 6,
        inset: CGFloat = 5
    ) -> Self {
        ASCollectionLayout(scrollDirection: .vertical, interSectionSpacing: 0) {
            ASCollectionLayoutSection { environment in
                let width = environment.container.effectiveContentSize.width
                let computed = width > 0 ? Int(floor(width / minItemWidth)) : minColumns
                let columns = min(max(computed, minColumns), maxColumns)
                let gridBlockSize = NSCollectionLayoutDimension.fractionalWidth(1 / CGFloat(columns))
                let item = NSCollectionLayoutItem(
                    layoutSize: NSCollectionLayoutSize(
                        widthDimension: gridBlockSize,
                        heightDimension: .fractionalHeight(1.0)))
                item.contentInsets = NSDirectionalEdgeInsets(top: inset, leading: inset, bottom: inset, trailing: inset)

                let itemsGroup = NSCollectionLayoutGroup.horizontal(
                    layoutSize: NSCollectionLayoutSize(
                        widthDimension: .fractionalWidth(1.0),
                        heightDimension: gridBlockSize),
                    subitems: [item])

                return NSCollectionLayoutSection(group: itemsGroup)
            }
        }
    }

    static func gridWithColum(_ colum: Int) -> Self {
        ASCollectionLayout(scrollDirection: .vertical, interSectionSpacing: 0) {
            ASCollectionLayoutSection {
                    let gridBlockSize = NSCollectionLayoutDimension.fractionalWidth(1 / CGFloat(colum))
                    let item = NSCollectionLayoutItem(
                        layoutSize: NSCollectionLayoutSize(
                            widthDimension: gridBlockSize,
                            heightDimension: .fractionalHeight(1.0)))
                    //                let inset = CGFloat(self.layoutState.itemInset)
                    let inset: CGFloat = 5
                    item.contentInsets = NSDirectionalEdgeInsets(top: inset, leading: inset, bottom: inset, trailing: inset)
                    
                    let itemsGroup = NSCollectionLayoutGroup.horizontal(
                        layoutSize: NSCollectionLayoutSize(
                            widthDimension: .fractionalWidth(1.0),
                            heightDimension: gridBlockSize),
                        subitems: [item])
                    
                    let section = NSCollectionLayoutSection(group: itemsGroup)
                    return section
            }
        }
    }
}

//struct XFCollectionView<T:Identifiable>: View {
//    var body: some View {
//        Text(/*@START_MENU_TOKEN@*/"Hello, World!"/*@END_MENU_TOKEN@*/)
//    }
//    
//    
//    
//}
//
//struct XFCollectionView_Previews: PreviewProvider {
//    static var previews: some View {
////        XFCollectionView<Int>()
//        Text("To do")
//    }
//}
