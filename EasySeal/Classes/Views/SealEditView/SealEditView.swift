//
//  SealEditView.swift // 文件名 SealEditView.swift
//  EasySeal // 所属 App 名称 EasySeal
//
//  Copyright © EasySeal Contributors. Licensed under GPL-3.0.
//

import SwiftUI // 导入 SwiftUI 框架，用于构建用户界面
import PathText // 导入 PathText 框架，一个用于在路径上绘制文本的第三方库

// 印章编辑视图
struct SealEditView: View {
    @State var seal: AnySeal // = AnySeal(RoundSeal.createDemo()) //= RoundSeal.createDemo() // 使用 @State 包装的属性，当其值改变时，SwiftUI 会自动更新视图。存储当前正在编辑的印章对象。
    
    var item: SealItem? // 一个可选的 SealItem 对象，如果是在编辑一个已存在的印章，则该值不为 nil
    
    @State private var isSaving = false
    @State private var showSaveFailedAlert = false
    @Binding var show: Bool // 一个绑定属性，从父视图传入，用于控制该视图的显示和隐藏
    
    @Environment(\.presentationMode) var presentationMode // 获取环境中的 presentationMode，用于关闭当前视图（例如在保存后）
    
    // 添加初始化方法
    init(seal: AnySeal, item: SealItem? = nil, show: Binding<Bool>) {
        self._seal = State(initialValue: seal) // 初始化 @State 属性 seal
        self.item = item // 初始化 item 属性
        self._show = show // 初始化 @Binding 属性 show
    }
    
    // 视图的主体内容
    var body: some View {
        VStack(spacing: 8) { // 使用垂直堆栈布局
            seal.seal.sealView // 显示当前印章的视图
                .padding(5) // 在印章视图周围添加 5 个点的内边距

            Text(seal.seal.physicalSizeDescription)
                .font(.caption.monospacedDigit().weight(.medium))
                .foregroundColor(.secondary)

            ScrollView(.vertical, showsIndicators: false) {
                editView // 显示用于编辑印章参数的视图
                    .padding(Edge.Set.init([.leading, .trailing, .bottom])) // 在编辑视图的左右及底部添加内边距
            }
        }
        .navigationBarItems(leading: // 设置导航栏左侧的按钮
                                Button(action: { // 创建一个取消按钮
                                    self.show = false // 点击时，将 show 设置为 false 以关闭此视图
                                }) {
                                    Text("Cancel".commonLocalize()) // 按钮的文本，并进行本地化
                                }.disabled(isSaving).accessibility(identifier: "Cancel") // 为按钮设置可访问性标识符，方便进行 UI 测试
                            ,trailing: Button(action: { // 设置导航栏右侧的按钮
                                guard !self.isSaving else { return }
                                self.isSaving = true
                                self.saveSeal { ok in
                                    if ok { // 仅在落盘成功后关闭页面
                                        self.presentationMode.wrappedValue.dismiss()
                                        self.show = false
                                    } else {
                                        self.isSaving = false
                                        self.showSaveFailedAlert = true
                                    }
                                }
                            }) {
                                Text("Save".localized()) // 按钮的文本，并进行本地化
                            }.disabled(isSaving).accessibility(identifier: "Save") // 为按钮设置可访问性标识符
        ).navigationBarTitle(Text(item?.effectiveName ?? "")).accessibility(identifier: "EditSeal") // 设置导航栏标题为印章名称，如果不存在则为空字符串
        .onAppear { ESDataManager.shared.preloadFonts() }
        .alert(isPresented: $showSaveFailedAlert) {
            Alert(
                title: Text("SaveError.sealSaveFailedTitle".localized()),
                message: Text("SaveError.sealSaveFailed".localized()),
                dismissButton: .default(Text("OK".commonLocalize()))
            )
        }
        .accentColor(Color.red) // 设置视图中所有控件的主题色为红色
        .interactiveDismissDisabled(isSaving)
    }
    
    // 一个计算属性，返回具体的编辑控件视图
    var editView: some View {
        seal.editViewWithItem($seal.seal) // 调用 seal 对象的 editViewWithItem 方法来获取相应的编辑 UI
    }
    
    // 保存印章的方法（主线程生成快照，后台异步原子落盘，避免卡顿与状态丢失）
    func saveSeal(completion: @escaping (Bool) -> Void) {
        let image = self.seal.sealView.asImage()
        if let item = self.item {
            ESDataManager.shared.updateSealItemWithSealImage(item, sealImage: image, config: self.seal, completion: completion)
        } else {
            ESDataManager.shared.createSealItemWithSealImage(image, config: self.seal, completion: completion)
        }
    }
}

// 用于在 Xcode 中预览 SealEditView 的结构体
struct SealEditView_Previews: PreviewProvider { // 遵循 PreviewProvider 协议
    @State static var show: Bool = true // 定义一个静态的状态变量 show，用于预览
    static var previews: some View { // 提供预览内容的计算属性
        SealEditView(seal: AnySeal(RoundSeal.createDemo()), show: $show) // 创建一个 SealEditView 实例用于预览，传入一个演示用的圆形印章数据
    }
}
