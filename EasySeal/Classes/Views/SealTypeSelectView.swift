//
//  SealMakeView.swift // 文件名 SealMakeView.swift
//  EasySeal // 所属 App 名称 EasySeal
//
//  Copyright © EasySeal Contributors. Licensed under GPL-3.0.
//

import SwiftUI // 导入 SwiftUI 框架，用于构建用户界面
import ASCollectionView // 导入 ASCollectionView 框架，一个用于显示集合视图的第三方库

// 定义印章种类的枚举
enum SealKind:String,Identifiable,CaseIterable {
    case  all,round,ellipse,triangle,square,rect // 枚举的成员：所有、圆形、椭圆形、三角形、正方形、矩形
    
    // 实现 Identifiable 协议，提供唯一标识符
    var id: String {
        return  rawValue // 返回枚举成员的原始字符串值作为 id
    }
    
    // 一个计算属性，为每个印章种类返回一个对应的 SF Symbol 图像
    var image: Image {
        switch self { // 根据不同的枚举成员返回不同的图像
        case .round:
            return .init(systemName: "circle") // 圆形
        case .ellipse:
            return .init(systemName: "capsule") // 椭圆形
        case .triangle:
            return .init(systemName: "triangle") // 三角形
        case .square:
            return .init(systemName: "square") // 正方形
        case .rect:
            return .init(systemName: "rectangle") // 矩形
        case .all:
            return .init(systemName: "square.grid.2x2") // 所有类型
            //        case .custom: // 被注释掉的自定义类型
            //            return .init(systemName: "pencil.and.outline")
            //        case .importSeal: // 被注释掉的导入印章类型
            //            return .init(systemName: "square.and.arrow.down")
        }
    }
}

// 定义印章领域分类的枚举
enum SealDomain: String, Identifiable, CaseIterable {
    case all, corporate, finance, engineering, logistics, medical, culture

    var id: String { rawValue }

    var title: String {
        switch (self, SealLanguage.current) {
        case (.all, .simplified): return "全部领域"
        case (.all, .traditional): return "全部領域"
        case (.all, .japanese): return "全業種"
        case (.all, .korean): return "전체 분야"
        case (.all, .german): return "Alle Bereiche"
        case (.all, .french): return "Tous domaines"
        case (.all, .english): return "All Categories"
        case (.all, .arabic): return "جميع الفئات"

        case (.corporate, .simplified): return "企业行政"
        case (.corporate, .traditional): return "企業行政"
        case (.corporate, .japanese): return "企業・総務"
        case (.corporate, .korean): return "기업·행정"
        case (.corporate, .german): return "Unternehmen"
        case (.corporate, .french): return "Entreprise"
        case (.corporate, .english): return "Corporate"
        case (.corporate, .arabic): return "الشركات والإدارة"

        case (.finance, .simplified): return "财税金融"
        case (.finance, .traditional): return "財稅金融"
        case (.finance, .japanese): return "財務・経理"
        case (.finance, .korean): return "재무·세무"
        case (.finance, .german): return "Finanzen"
        case (.finance, .french): return "Finance"
        case (.finance, .english): return "Finance"
        case (.finance, .arabic): return "المالية والضرائب"

        case (.engineering, .simplified): return "工程品控"
        case (.engineering, .traditional): return "工程品管"
        case (.engineering, .japanese): return "建築・品質"
        case (.engineering, .korean): return "건축·품질"
        case (.engineering, .german): return "Bau & Qualität"
        case (.engineering, .french): return "BTP & Qualité"
        case (.engineering, .english): return "Engineering"
        case (.engineering, .arabic): return "الهندسة والجودة"

        case (.logistics, .simplified): return "物流仓储"
        case (.logistics, .traditional): return "物流倉儲"
        case (.logistics, .japanese): return "物流・郵送"
        case (.logistics, .korean): return "물류·접수"
        case (.logistics, .german): return "Logistik"
        case (.logistics, .french): return "Logistique"
        case (.logistics, .english): return "Logistics"
        case (.logistics, .arabic): return "اللوجستيات والمستودعات"

        case (.medical, .simplified): return "医疗药事"
        case (.medical, .traditional): return "醫療藥事"
        case (.medical, .japanese): return "医療・調剤"
        case (.medical, .korean): return "의료·약국"
        case (.medical, .german): return "Medizin"
        case (.medical, .french): return "Médical"
        case (.medical, .english): return "Medical"
        case (.medical, .arabic): return "الطب والصيدلة"

        case (.culture, .simplified): return "文教书画"
        case (.culture, .traditional): return "文教書畫"
        case (.culture, .japanese): return "図書・篆刻"
        case (.culture, .korean): return "도서·전각"
        case (.culture, .german): return "Bibliothek"
        case (.culture, .french): return "Bibliothèque"
        case (.culture, .english): return "Library & Art"
        case (.culture, .arabic): return "الثقافة والمكتبات"
        }
    }

    private static var cachedTemplateSignature: (count: Int, firstID: String?, lastID: String?)?
    private static var classificationCache: [String: SealDomain] = [:]
    private static var cachedAvailableDomains: [SealDomain] = [.all]

    private static func ensureClassificationCache(for demos: [SealDemos.Demo]) {
        let signature = (count: demos.count, firstID: demos.first?.id, lastID: demos.last?.id)
        if let cached = cachedTemplateSignature,
           cached.count == signature.count,
           cached.firstID == signature.firstID,
           cached.lastID == signature.lastID {
            return
        }
        var map: [String: SealDomain] = [:]
        map.reserveCapacity(demos.count)
        var present = Set<SealDomain>()
        for demo in demos {
            let domain = computeDomain(for: demo)
            map[demo.id] = domain
            present.insert(domain)
        }
        classificationCache = map
        cachedAvailableDomains = [.all] + SealDomain.allCases.filter { $0 != .all && present.contains($0) }
        cachedTemplateSignature = signature
    }

    static func availableDomains(for demos: [SealDemos.Demo]) -> [SealDomain] {
        ensureClassificationCache(for: demos)
        return cachedAvailableDomains
    }

    static func classify(_ demo: SealDemos.Demo) -> SealDomain {
        ensureClassificationCache(for: SealDemos.allDemos)
        if let cached = classificationCache[demo.id] {
            return cached
        }
        let computed = computeDomain(for: demo)
        classificationCache[demo.id] = computed
        return computed
    }

    private static func computeDomain(for demo: SealDemos.Demo) -> SealDomain {
        let seal = demo.seal.seal
        let fields = seal.textContents.values.map { $0.content }.joined(separator: " ")
        let text = "\(demo.caption ?? "") \(fields)".lowercased()

        if text.contains("praxis") || text.contains("調剤") || text.contains("조제") || text.contains("lanr") || text.contains("bsnr") || text.contains("طبيب") || text.contains("عيادة") {
            return .medical
        }
        if demo.seal.shape == .triangle ||
            ["竣工", "报审", "送審", "aec", "ifc", "fertigung", "nur info", "nur zur information", "bpe", "bon pour exécution", "承認図", "준공도면", "qualified", "pass", "void", "検", "검수", "合格", "不合格", "作废", "作廢", "检验", "檢驗", "هندسية", "هندسي", "مهندس", "المراجعة الفنية", "مطابق", "الجودة"].contains(where: { text.contains($0) }) {
            return .engineering
        }
        if ["报关", "報關", "surrendered", "wareneingang", "warehouse", "réceptionné", "입고검수", "出入库", "驗收簽收", "在中", "書留", "折曲", "取扱注意", "발송", "접수", "eingang", "مستودع", "وارد", "صادر", "مستلم", "الشحنة"].contains(where: { text.contains($0) }) {
            return .logistics
        }
        if ["发票", "發票", "财务", "財務", "收讫", "收訖", "报销", "報銷", "銀行印", "은행", "deposit", "invoice", "ap coding", "accounts payable", "kontierung", "rechnungsprüfung", "bezahlt", "gebucht", "payé", "acquitté", "comptabilisé", "借方", "貸倒", "세금계산서", "회계", "지급", "사업자명판", "領収", "入金", "ضريبي", "المحاسبة", "المالية", "تم الدفع", "مدفوع", "الفواتير"].contains(where: { text.contains($0) }) {
            return .finance
        }
        if ["藏书", "藏書", "蔵書", "장서", "注销", "註銷", "払出図書", "제적", "폐기", "ex libris", "withdrawn", "ausgeschieden", "pilon", "篆", "引首", "闲章", "閒章", "吉语", "吉語", "落款", "雅号", "雅號", "두인", "낙관", "전서", "姓名方章", "三字名章", "name stamp", "seal script", "monogramm", "paraphe", "مكتبة", "ختم شخصي"].contains(where: { text.contains($0) }) ||
            seal.textContents[.mainTitle]?.font == .sealScript {
            return .culture
        }
        return .corporate
    }
}

// 印章类型选择视图
struct SealTypeSelectView: View {
    @Environment(\.presentationMode) var presentationMode // 获取环境中的 presentationMode，用于关闭当前视图
    @EnvironmentObject var manager: ESDataManager // 从环境中获取 ESDataManager 对象，用于数据管理
    
    private var shapeItems: [SealDemos.Demo] {
        switch selectType {
        case .round:
            return SealDemos.demos[.round] ?? []
        case .ellipse:
            return SealDemos.demos[.ellipse] ?? []
        case .triangle:
            return SealDemos.demos[.triangle] ?? []
        case .square:
            return SealDemos.demos[.square] ?? []
        case .rect:
            return SealDemos.demos[.rect] ?? []
        case .all:
            return SealDemos.allDemos
        }
    }

    private var availableDomains: [SealDomain] {
        SealDomain.availableDomains(for: SealDemos.allDemos)
    }

    // 根据当前选择的领域和形状提供演示数据
    var data: [SealDemos.Demo] {
        guard selectDomain != .all else { return shapeItems }
        return shapeItems.filter { SealDomain.classify($0) == selectDomain }
    }
    
    @Binding var show: Bool // 一个绑定属性，从父视图传入，用于控制该视图的显示和隐藏
    @State var selectType: SealKind = .all // 一个状态属性，存储当前选中的印章类型，默认为 .all
    @State var selectDomain: SealDomain = .all // 当前选中的领域分类，默认为 .all
    
    // 视图的主体内容
    var body: some View {
        NavigationView  { // 使用 NavigationView 来提供导航功能，如标题栏和按钮
            VStack(spacing: 8) { // 使用垂直堆栈布局
                // 领域分类筛选栏
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(availableDomains) { domain in
                            Button(action: { selectDomain = domain }) {
                                Text(verbatim: domain.title)
                                    .font(.caption.weight(.medium))
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .background(selectDomain == domain ? Color.accentColor : Color.secondary.opacity(0.15))
                                    .foregroundColor(selectDomain == domain ? Color(UIColor.systemBackground) : .primary)
                                    .cornerRadius(16)
                            }
                        }
                    }
                    .padding(.horizontal)
                }
                .padding(.top, 8)

                // 创建一个分段选择器，用于选择印章形状
                Picker("", selection: $selectType) {
                    ForEach(SealKind.allCases,id: \.self) { // 遍历所有 SealKind 枚举成员
                        $0.image // 将每个成员对应的图像作为选项
                    }
                }
                .pickerStyle(SegmentedPickerStyle()) // 设置选择器为分段样式
                .padding(.horizontal) // 在选择器周围添加内边距
                
                // 使用 ASCollectionView 显示印章样式的集合
                ASCollectionView(
                    section: section) // 数据源为下面的 section 计算属性
                    .layout(ASCollectionLayout<Int>.adaptiveGrid(minItemWidth: 170, minColumns: 3, maxColumns: 6)) // 自适应网格布局
                //                    .padding() // 被注释掉的内边距
            }.navigationBarTitle(Text("Choose seal style".localized()),displayMode: .inline) // 设置导航栏标题，并进行本地化
                .onAppear { manager.preloadFonts() }
                .onChange(of: manager.fontsRevision) { _, _ in
                    SealTemplatePreview.invalidateCache()
                }
                .navigationBarItems(leading: // 设置导航栏左侧的按钮
                    Button(action: { // 创建一个按钮
                        self.show = false // 点击按钮时，将 show 设置为 false 以关闭此视图
                    }, label: {
                        Text("Cancel".commonLocalize()) // 按钮的文本，并进行本地化
                    }).accessibility(identifier: "Cancel") // 为按钮设置可访问性标识符，方便进行 UI 测试
            )
        }.navigationViewStyle(StackNavigationViewStyle()) // 设置导航视图的样式为标准的堆栈样式
    }
}

// SealTypeSelectView 的扩展
extension SealTypeSelectView {
    typealias SectionID = Int // 为 Section 的 ID 定义一个类型别名 Int
    // 一个计算属性，配置 ASCollectionView 的 section
    var section: ASCollectionViewSection<SectionID> {
        ASCollectionViewSection(
            id: 0, // Section 的 ID
            data: data, // Section 的数据源
            //            selectedItems: $selectedItems, // 被注释掉的选中项绑定
            onCellEvent: onCellEvent // 单元格事件的回调函数
            )
        { (item, state) in // 定义每个单元格（cell）的内容和外观
            ZStack(alignment: .bottomTrailing) // 使用 ZStack 布局，允许视图重叠
            {
                GeometryReader // 使用 GeometryReader 获取父视图的尺寸信息
                    { geom in
                        // 创建一个导航链接，点击后会跳转到目标视图
                        NavigationLink(destination: self.destinationForItem(item)) {
                            VStack(spacing: 2) {
                                SealTemplatePreview(seal: item.seal, manager: manager)
                                if let caption = item.caption {
                                    Text(verbatim: caption)
                                        .font(.caption2)
                                        .foregroundColor(.secondary)
                                }
                            }
                                .padding() // 在图片周围添加内边距
                                .frame(width: geom.size.width, height: geom.size.height) // 设置框架大小与父视图相同
                                .border(Color.accentColor) // 添加一个主题色的边框
                                .clipped() // 裁剪掉超出框架部分的内容
                        }
                        .buttonStyle(PlainButtonStyle()) // 设置按钮样式为朴素样式，以避免默认的按钮背景等效果
                        // .disabled(self.isEditMode == .active) // 被注释掉的代码，可能用于在编辑模式下禁用导航
                }
            }
        }
    }
    
    // 处理单元格事件的函数（当前为空实现）
    func onCellEvent(_ event: CellEvent<SealDemos.Demo>) {
    }
    
    // 根据传入的 item 创建并返回目标视图（印章编辑视图）
    func destinationForItem(_ item: SealDemos.Demo) -> some View {
        ScrollView(.vertical) { // 使用一个垂直滚动的视图包裹编辑视图
            SealEditView(seal:item.seal, item: nil, show: $show) // 创建 SealEditView 实例，并传递所需的数据
        }
            .navigationBarTitle("", displayMode: .inline) // 在目标视图中，设置一个空的导航栏标题
    }
}

// 用于在 Xcode 中预览 SealTypeSelectView 的结构体
struct SealTypeSelectView_Previews: PreviewProvider {
    @State static var show = true // 定义一个静态的状态变量 show，用于预览
    
    // 提供预览内容的计算属性
    static var previews: some View {
        SealTypeSelectView(show: self.$show) // 创建 SealTypeSelectView 的实例以供预览
    }
}

private struct SealTemplatePreview: View {
    let seal: AnySeal
    @ObservedObject var manager: ESDataManager
    @State private var renderedImage: UIImage?
    @State private var renderedCacheKey: String = ""

    private static let previewCache: NSCache<NSString, UIImage> = {
        let cache = NSCache<NSString, UIImage>()
        cache.countLimit = 120
        cache.totalCostLimit = 32 * 1024 * 1024
        return cache
    }()

    static func invalidateCache() {
        previewCache.removeAllObjects()
    }

    private var cacheKeyString: String {
        "\(seal.id)-f\(manager.fontsRevision)"
    }

    private var idealSize: CGSize {
        switch seal.shape {
        case .round:
            let d = (seal.seal as? RoundSeal)?.faceDiameter ?? 300
            return CGSize(width: d, height: d)
        case .ellipse:
            let w = 240 * ((seal.seal as? EllipseSeal)?.widthAspectHeight ?? 1.5)
            return CGSize(width: w, height: 240)
        case .triangle:
            return CGSize(width: 250, height: 250)
        case .rect:
            return (seal.seal as? RectSeal)?.contentSizeIn(CGSize(width: 200, height: 200))
                ?? CGSize(width: 200, height: 200)
        case .square, .custom, .importSeal:
            return CGSize(width: 200, height: 200)
        }
    }

    var body: some View {
        let taskKey = cacheKeyString
        let cacheKey = taskKey as NSString
        let validStateImage = renderedCacheKey == taskKey ? renderedImage : nil
        let displayImage = Self.previewCache.object(forKey: cacheKey) ?? validStateImage

        Group {
            if let displayImage {
                Image(uiImage: displayImage)
                    .resizable()
                    .renderingMode(.original)
                    .scaledToFit()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                GeometryReader { cell in
                    let size = idealSize
                    seal.sealView
                        .fixedSize()
                        .scaleEffect(min(cell.size.width / max(size.width, 1),
                                         cell.size.height / max(size.height, 1)))
                        .position(x: cell.size.width / 2, y: cell.size.height / 2)
                }
                .drawingGroup()
            }
        }
        .task(id: taskKey) {
            let key = taskKey as NSString
            if let cached = Self.previewCache.object(forKey: key) {
                renderedImage = cached
                renderedCacheKey = taskKey
                return
            }
            await Task.yield()
            guard !Task.isCancelled else { return }
            let size = idealSize
            let maxIdeal = max(size.width, size.height, 1)
            let displayScale = UIWindow.activeDisplayScale
            let targetPixels = min(360, 180 * displayScale)
            let renderScale = max(0.5, min(displayScale, targetPixels / maxIdeal))
            let snapshot = seal.sealView.asImage(scale: renderScale)
            let prepared = await Task.detached(priority: .userInitiated) {
                snapshot.preparingForDisplay() ?? snapshot
            }.value
            guard !Task.isCancelled else { return }
            let cost = prepared.cgImage.map { $0.bytesPerRow * $0.height }
                ?? Int(prepared.size.width * prepared.scale * prepared.size.height * prepared.scale * 4)
            Self.previewCache.setObject(prepared, forKey: key, cost: cost)
            renderedImage = prepared
            renderedCacheKey = taskKey
        }
    }
}
