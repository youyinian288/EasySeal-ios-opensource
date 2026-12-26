//
//  SealDemos.swift
//  EasySeal
//
//  Copyright © EasySeal Contributors. Licensed under GPL-3.0.
//

import Foundation
import UIKit

// MARK: - SealDemos
/**
内置印章（Seal）演示数据，主要用于演示和预览。
定义了多种类型的印章样例（圆形、方形、椭圆、三角等）。
提供了加载本地 JSON 文件的工具函数。
便于在应用中展示印章模板或示例。
*/
struct SealDemos {
    struct Demo: Codable, Identifiable {
        var seal: AnySeal
        var caption: String? = nil

        var id: String {
            return seal.id
        }
    }

    private static var cachedTemplates: (language: SealLanguage, region: String?, day: Date, templates: [SealShape: [Demo]], all: [Demo])?

    static var demos: [SealShape: [Demo]] {
        ensureCachedTemplates().templates
    }

    static var allDemos: [Demo] {
        ensureCachedTemplates().all
    }

    private static func ensureCachedTemplates() -> (language: SealLanguage, region: String?, day: Date, templates: [SealShape: [Demo]], all: [Demo]) {
        let language = SealLanguage.current
        let region = Locale.current.region?.identifier
        let day = Calendar.current.startOfDay(for: Date())
        if let cache = cachedTemplates, cache.language == language, cache.region == region, cache.day == day {
            return cache
        }
        let templates = makeTemplates(for: language)
        let all = sortAllDemos(from: templates, language: language)
        let entry = (language: language, region: region, day: day, templates: templates, all: all)
        cachedTemplates = entry
        return entry
    }

    private static func makeTemplates(for language: SealLanguage) -> [SealShape: [Demo]] {
        switch language {
        case .japanese:
            var seals = officeSeals(
                names: ["佐藤", "鈴木", "高橋", "田中"], company: "青葉株式会社",
                squareTitles: ["青葉株式会社之印", "青葉書房", "営業部印", "山田太郎"],
                departments: ["総務部", "経理部", "営業部"],
                statuses: ["確認済", "受付済", "処理済", "領収済", "検収済", "至急", "社外秘", "入金済", "照合済", "極秘", "原本", "写し", "回覧", "要返信", "親展", "再提出"],
                inspection: "検", nameFont: .mincho, officeFont: .hiraginoSans,
                squareLayout: .columns, ink: .vermilion)
            let dateSeal = RoundSeal(color: .vermilion, lineWidth: 7, textContents: [
                .mainTitle: templateText("総務部", .hiraginoSans, 48),
                .dateString: templateText(sampleDate, .hiraginoSans, 40),
                .subTitle: templateText("佐藤", .mincho, 52)
            ], centerImage: .none)
            seals[.round, default: []].append(Demo(seal: AnySeal(dateSeal), caption: "日付印"))
            for status in ["承認済", "承認", "確認", "済"] {
                var title = templateText(status, .hiraginoSans, status.count == 1 ? 100 : 68)
                title.layout = .horizontal
                let mark = RoundSeal(color: .vermilion, lineWidth: 8,
                                     textContents: [.mainTitle: title], centerImage: .none)
                seals[.round, default: []].append(Demo(seal: AnySeal(mark)))
            }
            let envelopes = ["請求書在中", "見積書在中", "納品書在中"].map {
                plate([$0], caption: "在中印", font: .hiraginoSans, color: .blue, layout: .vertical)
            }
            let mail = ["簡易書留", "折曲厳禁", "取扱注意"].map {
                plate([$0], caption: "郵便印", font: .hiraginoSans, color: .vermilion)
            }
            let accounts = ["借方合計", "貸倒引当金"].map {
                plate([$0], caption: "科目印", font: .mincho, color: .black)
            }
            let english = ["PAID", "SAMPLE"].map {
                plate([$0], caption: "英文印", font: .arial, color: .blue)
            }
            seals[.rect] = envelopes + mail + accounts + english + (seals[.rect] ?? [])
            // Japanese seal-script business & calligraphy templates (appended to preserve featured order)
            seals[.round, default: []].append(contentsOf: [
                sealScriptRound("鈴木", caption: "実印・篆書", carving: .yang),
                sealScriptRound("高橋", caption: "銀行印・篆書", carving: .yang),
            ])
            seals[.square, default: []].append(contentsOf: [
                sealScriptSquare("青葉株式会社之印", caption: "角印・篆書", carving: .yang, frame: .single, fontSize: 68),
                sealScriptSquare("朝日商事之印", caption: "白文角印", carving: .yin, frame: .outerBorder, fontSize: 70),
                sealScriptSquare("一期一会", caption: "落款印・白文", carving: .yin, frame: .grid, fontSize: 76),
                sealScriptSquare("雅印", caption: "雅号印・朱文", carving: .yang, frame: .outerBorder, fontSize: 78),
            ])
            seals[.rect, default: []].append(
                sealScriptLeisureRect("風月", caption: "引首印", carving: .yin, frame: .outerBorder)
            )
            let reiwaDateSeal = RoundSeal(color: .vermilion, lineWidth: 7, textContents: [
                .mainTitle: templateText("経理部", .hiraginoSans, 48),
                .dateString: templateText(SealDateHelper.reiwaShort(), .hiraginoSans, 40),
                .subTitle: templateText("鈴木", .mincho, 52)
            ], centerImage: .none, physicalWidthMm: 15, physicalHeightMm: 15)
            seals[.round, default: []].append(Demo(seal: AnySeal(reiwaDateSeal), caption: "和暦日付印（令和）"))
            seals[.rect, default: []].append(contentsOf: [
                dateStamp("調剤済", date: sampleDate, footer: "薬剤師：________", caption: "調剤済", font: .mincho, color: .blue, dateColor: .vermilion, mmSize: (49, 28)),
                sealScriptLeisureRect("青葉文庫蔵書", caption: "蔵書印", carving: .yang, frame: .outerBorder),
                plate(["払出図書"], caption: "払出図書", font: .hiraginoSans, color: .black),
                plate(["承認図"], caption: "承認図", font: .hiraginoSans, color: .blue),
            ])
            return seals
        case .korean:
            var seals = officeSeals(
                names: ["김민수", "이서연", "박지훈", "최유진"], company: "한빛주식회사",
                squareTitles: ["김민수인", "한빛상사", "대표이사", "인사팀", "한빛재단직인", "한빛교육원장인"],
                departments: ["총무팀", "회계팀", "영업팀"],
                statuses: ["결재", "접수", "검토완료", "승인", "반려", "재검토", "대외비", "지급 완료", "확인", "긴급", "처리완료", "사본", "원본대조필"],
                inspection: "검수", nameFont: .koreanGothic, officeFont: .koreanGothic,
                squareLayout: .rows, ink: .red)
            var approver = templateText("이수진", .koreanGothic, 36)
            approver.layout = .horizontal
            let approval = RoundSeal(lineWidth: 4, textContents: [.mainTitle: approver],
                                     centerImage: .none, faceDiameter: 160)
            seals[.round, default: []].append(Demo(seal: AnySeal(approval), caption: "결재인"))
            for (company, innerRing) in [("한빛주식회사", false), ("주식회사새봄", true)] {
                let companySeal = RoundSeal(lineWidth: 7, textContents: [
                    .mainTitle: templateText(company, .koreanGothic, 39),
                    .subTitle: templateText("대표이사", .koreanMyeongjo, 60)
                ], centerImage: .none, corporateInnerRing: innerRing)
                seals[.round, default: []].append(Demo(seal: AnySeal(companySeal), caption: innerRing ? "회사 직인" : "사용인감"))
            }
            let oval = EllipseSeal(lineWidth: 6, textContents: [
                .mainTitle: templateText("정하늘", .koreanMyeongjo, 60)
            ], centerImage: .none, portraitName: true)
            seals[.ellipse, default: []].append(Demo(seal: AnySeal(oval), caption: "성명인"))
            let plates = [
                plate(["한빛상사", "대표 김민수", "등록번호 000-00-00000"],
                      caption: "사업자명판", font: .koreanGothic, color: .blue),
                plate(["한빛상사 총무팀", "주소를 입력하세요"],
                      caption: "주소인", font: .koreanGothic, color: .black),
                plate(["접수", sampleDate, "문서번호 001"],
                      caption: "접수인", font: .koreanGothic, color: .red),
                plate(["발송", sampleDate, "총무팀"],
                      caption: "발송인", font: .koreanGothic, color: .blue)
            ]
            seals[.rect] = plates + (seals[.rect] ?? [])
            // Korean hanja seal-script personal/corporate & calligraphy templates
            seals[.round, default: []].append(
                sealScriptRound("金敏秀印", caption: "전서 성명인", carving: .yang, layout: .columns)
            )
            seals[.square, default: []].append(contentsOf: [
                sealScriptSquare("李瑞妍印", caption: "전서 음각인", carving: .yin, frame: .outerBorder, fontSize: 76),
                sealScriptSquare("代表理事之印", caption: "전서 직인", carving: .yang, frame: .outerBorder, fontSize: 70),
                sealScriptSquare("清風明月", caption: "낙관 음각", carving: .yin, frame: .grid, fontSize: 76),
            ])
            seals[.rect, default: []].append(
                sealScriptLeisureRect("墨香", caption: "두인", carving: .yin, frame: .outerBorder)
            )
            seals[.rect, default: []].append(contentsOf: [
                dateStamp("입고검수", date: sampleDate, footer: "담당: ________", caption: "입고검수", font: .koreanGothic, color: .blue, dateColor: .red, mmSize: (49, 28)),
                dateStamp("조제필", date: sampleDate, footer: "조제약사: ________", caption: "조제필", font: .koreanGothic, color: .blue, dateColor: .red, mmSize: (49, 28)),
                sealScriptLeisureRect("한빛문고장서", caption: "장서인", carving: .yang, frame: .outerBorder, font: .koreanMyeongjo),
                plate(["제적 · 폐기"], caption: "제적·폐기인", font: .koreanGothic, color: .black),
                plate(["준공도면"], caption: "준공도면", font: .koreanGothic, color: .red),
            ])
            return seals
        case .english:
            return englishSeals()
        case .german:
            return germanSeals()
        case .french:
            return frenchSeals()
        case .arabic:
            return arabicSeals()
        case .simplified:
            return chineseSeals(font: .songtiSC, traditional: false)
        case .traditional:
            return traditionalChineseSeals()
        }
    }

    private static func englishSeals() -> [SealShape: [Demo]] {
        let roundCorporate = RoundSeal(color: .red, lineWidth: 10, textContents: [
            .mainTitle: templateText("ACME GLOBAL TECH INC.", .arial, 26, offset: 32),
            .subTitle: templateText("CORPORATE SEAL", .arial, 24),
            .codeString: templateText("NO. 202600188", .arial, 20, offset: 10),
        ], centerImage: .init(image: .star, side: 52, offset: 0))

        let roundContract = RoundSeal(color: .vermilion, lineWidth: 10, textContents: [
            .mainTitle: templateText("ACME GLOBAL TECH INC.", .arial, 26, offset: 32),
            .subTitle: templateText("CONTRACT", .arial, 24),
            .codeString: templateText("VERIFIED 2026", .arial, 20, offset: 10),
        ], centerImage: .init(image: .star, side: 48, offset: 0))

        let roundUK = RoundSeal(color: .navy, lineWidth: 9, textContents: [
            .mainTitle: templateText("ALBION DIGITAL LTD", .arial, 26),
            .subTitle: templateText("ENGLAND\n& WALES", .arial, 24),
            .codeString: templateText("CRN 14289501", .arial, 19),
        ], centerImage: .none, corporateInnerRing: true)

        let roundAU = RoundSeal(color: .navy, lineWidth: 9, textContents: [
            .mainTitle: templateText("SOUTHERN CROSS PTY LTD", .arial, 25),
            .subTitle: templateText("COMMON\nSEAL", .arial, 24),
            .codeString: templateText("ACN 614 289 501", .arial, 19),
        ], centerImage: .none, corporateInnerRing: true)

        let ovalInvoice = EllipseSeal(color: .red, lineWidth: 10, textContents: [
            .mainTitle: templateText("ACME GLOBAL CORP.", .arial, 26, offset: 28),
            .subTitle: templateText("INVOICE", .arial, 26, offset: -12),
            .codeString: templateText("TAX ID 91-884201", .arial, 18, offset: 12),
        ], centerImage: .none)

        let ovalOfficial = EllipseSeal(color: .blue, lineWidth: 10, textContents: [
            .mainTitle: templateText("ACME GLOBAL CORP.", .arial, 26, offset: 28),
            .subTitle: templateText("OFFICIAL", .arial, 28, offset: -14),
        ], centerImage: .init(image: .star, side: 44, offset: 0))

        var alexTitle = templateText("ALEX", .arial, 64)
        alexTitle.layout = .horizontal
        let nameSquare = Demo(
            seal: AnySeal(SquareSeal(color: .red, lineWidth: 8, textContents: [.mainTitle: alexTitle])),
            caption: "Name Stamp"
        )
        let sealScriptStamp = sealScriptSquare("福", caption: "Seal Script", carving: .yang, frame: .outerBorder, fontSize: 120)

        let rectStamps: [Demo] = [
            tableStamp(
                "SUBMITTAL REVIEW",
                rows: [
                    ("PROJECT", "North Tower Phase II"),
                    ("DRAWING / SPEC", "A-204 / Rev. 3"),
                    ("STATUS", "APPROVED AS NOTED"),
                    ("BY / REVIEWER", "J. Miller"),
                    ("DATE", sampleDateEN)
                ],
                caption: "AEC Review 3×2\"",
                font: .arial,
                color: .navy,
                dateColor: .vermilion,
                mmSize: (76.2, 50.8)
            ),
            tableStamp(
                "ACCOUNTS PAYABLE",
                rows: [
                    ("GL ACCOUNT", "6140-00"),
                    ("COST CENTER", "ENG-210"),
                    ("PO NUMBER", "PO-2026-084"),
                    ("APPROVED BY", "S. Chen"),
                    ("DATE", sampleDateEN)
                ],
                caption: "AP Coding 2.5×1.5\"",
                font: .arial,
                color: .navy,
                dateColor: .vermilion,
                mmSize: (63.5, 38.1)
            ),
            multilinePlate(
                "RECEIVED\n\(sampleDateEN)\nBY: ____________\nPO#: ___________",
                caption: "Received + Sign",
                font: .arial,
                color: .navy,
                boldHeader: true,
                mmSize: (38.1, 57.15),
                fontSize: 22
            ),
            dateStamp("APPROVED", date: sampleDateEN, footer: "BY: ____________", caption: "Approved + Date", font: .arial, color: .green, dateColor: .navy, mmSize: (50.8, 25.4)),
            dateStamp("PAID", date: sampleDateEN, footer: "CHECK / ACH # ______", caption: "Paid + Date", font: .arial, color: .navy, dateColor: .vermilion, mmSize: (50.8, 25.4)),
            dateStamp("RECEIVED", date: sampleDateEN, footer: nil, caption: "Received + Date", font: .arial, color: .navy, dateColor: .vermilion, mmSize: (50.8, 25.4)),
            multilinePlate(
                "NORTHSTAR LOGISTICS LLC\n450 Market St, Suite 1200\nSan Francisco, CA 94105\nTel: (415) 555-0192",
                caption: "Address Block 2.5×1\"",
                font: .arial,
                color: .navy,
                boldHeader: true,
                mmSize: (63.5, 25.4),
                fontSize: 20
            ),
            plate(["APPROVED"], caption: "Approval", font: .arial, color: .vermilion),
            plate(["PAID"], caption: "Accounting", font: .arial, color: .blue),
            plate(["CONFIDENTIAL"], caption: "Confidential", font: .arial, color: .red),
            plate(["URGENT"], caption: "Urgent", font: .arial, color: .red),
            plate(["DRAFT"], caption: "Draft", font: .arial, color: .black),
            plate(["SAMPLE"], caption: "Sample", font: .arial, color: .black),
            plate(["SURRENDERED"], caption: "Surrendered", font: .arial, color: .red),
            plate(["WITHDRAWN"], caption: "Withdrawn", font: .arial, color: .black),
            plate(["ISSUED FOR CONSTRUCTION", "IFC · REV 01"], caption: "IFC", font: .arial, color: .red),
            multilinePlate(
                "FOR DEPOSIT ONLY\nACME HOLDINGS INC.\nACCOUNT # 000-1234-5678",
                caption: "For Deposit Only",
                font: .arial,
                color: .navy,
                boldHeader: true,
                mmSize: (58, 22),
                fontSize: 22
            ),
            tableStamp(
                "WAREHOUSE RECEIVING",
                rows: [
                    ("DATE RECEIVED", sampleDateEN),
                    ("QTY / CARTONS", "____ / ____"),
                    ("CONDITION / TEMP", "[ ] INTACT  [ ] DAMAGED"),
                    ("INSPECTED BY", "____________")
                ],
                caption: "Warehouse Receiving",
                font: .arial,
                color: .navy,
                dateColor: .vermilion,
                mmSize: (64, 40)
            ),
            multilinePlate(
                "EX LIBRIS\nFROM THE LIBRARY OF\nALEXANDER CHEN",
                caption: "Ex Libris",
                font: .arial,
                color: .black,
                boldHeader: true,
                mmSize: (45, 27),
                fontSize: 22
            ),
        ]

        let passTriangle = TriangleSeal(color: .blue, lineWidth: 6, textContents: [
            .mainTitle: templateText("PASS", .arial, 34, offset: 0),
            .subTitle: templateText("QC", .arial, 24, offset: 0),
        ], isThirdSideUp: false, subType: .twoAspectOne)

        let voidTriangle = TriangleSeal(color: .red, lineWidth: 6, textContents: [
            .mainTitle: templateText("VOID", .arial, 48, offset: -16),
        ], isThirdSideUp: true, subType: .single)

        let scallopedPatented = RoundSeal(color: .blue, lineWidth: 8, textContents: [
            .mainTitle: templateText("PATENTED  PATENTED", .arial, 22, offset: 0),
            .subTitle: templateText("PATENTED", .arial, 44, offset: 0),
            .codeString: templateText("PATENTED  PATENTED", .arial, 22, offset: 0),
        ], centerImage: .none, borderStyle: .scalloped, bannerStyle: .tilted, distressed: true)

        let serratedCertified = RoundSeal(color: .red, lineWidth: 8, textContents: [
            .mainTitle: templateText("QUALITY CONTROL", .arial, 22, offset: 0),
            .subTitle: templateText("CERTIFIED", .arial, 42, offset: 0),
            .codeString: templateText("QUALITY CONTROL", .arial, 22, offset: 0),
        ], centerImage: .init(image: .crown, side: 38, offset: 0), borderStyle: .serrated, bannerStyle: .horizontal, bannerVariant: .solidFill, distressed: true)

        let starRingIncrease = RoundSeal(color: .red, lineWidth: 8, textContents: [
            .mainTitle: templateText("INCREASE  INCREASE", .arial, 22, offset: 0),
            .subTitle: templateText("INCREASE", .arial, 44, offset: 0),
            .codeString: templateText("INCREASE  INCREASE", .arial, 22, offset: 0),
        ], centerImage: .none, borderStyle: .starRing, bannerStyle: .tilted, bannerVariant: .borderless, distressed: true)

        let shieldCertified = RoundSeal(color: .navy, lineWidth: 8, textContents: [
            .mainTitle: templateText("QUALITY ASSURANCE", .arial, 20, offset: 0),
            .subTitle: templateText("VERIFIED", .arial, 38, offset: 0),
        ], centerImage: .init(image: .shieldCheck, side: 42, offset: 0), borderStyle: .shield, bannerStyle: .horizontal, bannerVariant: .solidFill)

        let diamondQC = RoundSeal(color: .green, lineWidth: 8, textContents: [
            .subTitle: templateText("QC PASS", .arial, 38, offset: 0),
        ], centerImage: .none, borderStyle: .diamond, bannerStyle: .horizontal, bannerVariant: .doubleLine)

        let bilingualCN = RoundSeal(color: .red, lineWidth: 8, textContents: [
            .mainTitle: templateText("ACME INTERNATIONAL TRADING CO., LTD.", .arial, 22, offset: 0),
            .detail: templateText("艾克国际贸易有限公司", .songtiSC, 24, offset: 0),
        ], centerImage: .init(image: .star, side: 46, offset: 0), bilingualRing: true)

        return [
            .round: [
                Demo(seal: AnySeal(roundCorporate), caption: "Corporate Seal"),
                Demo(seal: AnySeal(roundContract), caption: "Contract Seal"),
                Demo(seal: AnySeal(bilingualCN), caption: "Bilingual CN/EN Seal"),
                Demo(seal: AnySeal(roundUK), caption: "UK Company Seal"),
                Demo(seal: AnySeal(roundAU), caption: "AU Common Seal"),
                Demo(seal: AnySeal(scallopedPatented), caption: "Scalloped Banner"),
                Demo(seal: AnySeal(serratedCertified), caption: "Serrated Certified"),
                Demo(seal: AnySeal(starRingIncrease), caption: "Star Ring Stamp"),
                Demo(seal: AnySeal(shieldCertified), caption: "Shield Badge"),
                Demo(seal: AnySeal(diamondQC), caption: "Diamond QC"),
            ],
            .ellipse: [
                Demo(seal: AnySeal(ovalInvoice), caption: "Invoice Seal"),
                Demo(seal: AnySeal(ovalOfficial), caption: "Official Seal"),
            ],
            .square: [nameSquare, sealScriptStamp],
            .rect: rectStamps,
            .triangle: [
                Demo(seal: AnySeal(passTriangle), caption: "QC Passed"),
                Demo(seal: AnySeal(voidTriangle), caption: "Void"),
            ],
        ]
    }

    private static func germanSeals() -> [SealShape: [Demo]] {
        let roundCompany = RoundSeal(color: .navy, lineWidth: 9, textContents: [
            .mainTitle: templateText("MUSTERBAU GMBH", .arial, 26),
            .subTitle: templateText("GESCHÄFTS-\nFÜHRUNG", .arial, 22),
            .codeString: templateText("MÜNCHEN · DE", .arial, 19),
        ], centerImage: .none, corporateInnerRing: true)

        let roundChecked = RoundSeal(color: .vermilion, lineWidth: 9, textContents: [
            .mainTitle: templateText("GEPRÜFT", .arial, 30),
            .dateString: templateText(sampleDateDE, .arial, 24),
            .subTitle: templateText("BUCHHALTUNG", .arial, 22),
        ], centerImage: .none)

        let ovalDept = EllipseSeal(color: .navy, lineWidth: 8, textContents: [
            .mainTitle: templateText("MUSTERBAU GMBH", .arial, 24, offset: 26),
            .subTitle: templateText("EINGANG", .arial, 28, offset: -10),
            .codeString: templateText("BUCHHALTUNG", .arial, 18, offset: 12),
        ], centerImage: .none)

        let rectStamps: [Demo] = [
            tableStamp(
                "KONTIERUNG",
                rows: [
                    ("Konto / KSt.", "4980 / 100"),
                    ("Gegenkonto", "70000"),
                    ("Betrag", "1.240,00 €"),
                    ("Steuerschl.", "VSt 19 %"),
                    ("Gebucht am", sampleDateDE),
                    ("Freigabe", "M. Weber")
                ],
                caption: "Kontierungsstempel 60×40",
                font: .arial,
                color: .navy,
                dateColor: .vermilion,
                mmSize: (60, 40)
            ),
            tableStamp(
                "RECHNUNGSPRÜFUNG",
                rows: [
                    ("Sachlich richtig", "Ja / 100 %"),
                    ("Rechnerisch", "Geprüft"),
                    ("Zahlungsziel", "14 Tage"),
                    ("Skonto", "2 %"),
                    ("Konto", "4400"),
                    ("Freigabe / Datum", sampleDateDE)
                ],
                caption: "Rechnungsprüfung 74×48",
                font: .arial,
                color: .navy,
                dateColor: .vermilion,
                mmSize: (74, 48)
            ),
            dateStamp("EINGEGANGEN", date: sampleDateDE, footer: "Buchhaltung / Weitergeleitet", caption: "Eingangsstempel 49×28", font: .arial, color: .navy, dateColor: .vermilion, mmSize: (49, 28)),
            multilinePlate(
                "Musterbau GmbH\nIndustriestraße 42\n80333 München · Deutschland\nUSt-IdNr.: DE123456789\nHRB 248910 · AG München",
                caption: "Firmenstempel DE 58×22",
                font: .arial,
                color: .navy,
                boldHeader: true,
                mmSize: (58, 22),
                fontSize: 19
            ),
            multilinePlate(
                "Alpenwerk KG\nMariahilfer Str. 18 · 1070 Wien\nUID: ATU12345678\nFN 412890a · HG Wien",
                caption: "Firmenstempel AT 47×18",
                font: .arial,
                color: .navy,
                boldHeader: true,
                mmSize: (47, 18),
                fontSize: 19
            ),
            multilinePlate(
                "Helvetia Technik AG\nBahnhofplatz 9 · 8001 Zürich\nUID: CHE-123.456.789 MWST\nTel. +41 44 500 20 10",
                caption: "Firmenstempel CH 57×21",
                font: .arial,
                color: .navy,
                boldHeader: true,
                mmSize: (57, 21),
                fontSize: 19
            ),
            multilinePlate(
                "Dr. med. Clara Hoffmann\nFachärztin für Allgemeinmedizin\nGoethestraße 14 · 60313 Frankfurt\nLANR: 1234567 · Tel. 069 / 440120",
                caption: "Praxisstempel 58×22",
                font: .arial,
                color: .navy,
                boldHeader: true,
                mmSize: (58, 22),
                fontSize: 19
            ),
            dateStamp("BEZAHLT", date: sampleDateDE, footer: "Beleg / Überweisung", caption: "Bezahlt + Datum", font: .arial, color: .green, dateColor: .navy, mmSize: (49, 28)),
            plate(["GEPRÜFT"], caption: "Geprüft", font: .arial, color: .navy),
            plate(["FREIGEGEBEN"], caption: "Freigegeben", font: .arial, color: .green),
            plate(["ENTWURF"], caption: "Entwurf", font: .arial, color: .black),
            plate(["VERTRAULICH"], caption: "Vertraulich", font: .arial, color: .vermilion),
            plate(["KOPIE"], caption: "Kopie", font: .arial, color: .red),
            plate(["STORNO"], caption: "Storno", font: .arial, color: .red),
            tableStamp(
                "WARENEINGANG · PRÜFUNG",
                rows: [
                    ("Eingangsdatum", sampleDateDE),
                    ("Verpackung i.O.", "[ ] Ja   [ ] Nein"),
                    ("Ware vollständig", "[ ] Ja   [ ] Mangel:"),
                    ("Geprüft / Kürzel", "____________")
                ],
                caption: "Wareneingang 66×45",
                font: .arial,
                color: .navy,
                dateColor: .vermilion,
                mmSize: (66, 45)
            ),
            plate(["FERTIGUNG FREIGEGEBEN"], caption: "Fertigung", font: .arial, color: .green),
            plate(["NUR ZUR INFORMATION"], caption: "Nur Info", font: .arial, color: .navy),
            plate(["AUSGESCHIEDEN"], caption: "Ausgeschieden", font: .arial, color: .black),
        ]

        var mwTitle = templateText("M.W.", .arial, 64)
        mwTitle.layout = .horizontal
        let initialSquare = Demo(
            seal: AnySeal(SquareSeal(color: .navy, lineWidth: 8, textContents: [.mainTitle: mwTitle])),
            caption: "Monogramm"
        )

        return [
            .round: [
                Demo(seal: AnySeal(roundCompany), caption: "Rundstempel GmbH"),
                Demo(seal: AnySeal(roundChecked), caption: "Prüfstempel Rund"),
            ],
            .ellipse: [
                Demo(seal: AnySeal(ovalDept), caption: "Ovalstempel"),
            ],
            .square: [initialSquare],
            .rect: rectStamps,
        ]
    }

    private static func frenchSeals() -> [SealShape: [Demo]] {
        let roundCompany = RoundSeal(color: .navy, lineWidth: 9, textContents: [
            .mainTitle: templateText("ATELIER LUMIÈRE SAS", .arial, 26),
            .subTitle: templateText("PARIS\nFRANCE", .arial, 24),
            .codeString: templateText("SIREN 842 195 304", .arial, 19),
        ], centerImage: .none, corporateInnerRing: true)

        let roundAgreement = RoundSeal(color: .vermilion, lineWidth: 9, textContents: [
            .mainTitle: templateText("BON POUR ACCORD", .arial, 26),
            .dateString: templateText(sampleDateFR, .arial, 24),
            .subTitle: templateText("COMPTABILITÉ", .arial, 20),
        ], centerImage: .none)

        let ovalCompany = EllipseSeal(color: .navy, lineWidth: 8, textContents: [
            .mainTitle: templateText("ATELIER LUMIÈRE SAS", .arial, 24, offset: 26),
            .subTitle: templateText("DIRECTION", .arial, 28, offset: -10),
            .codeString: templateText("75002 PARIS", .arial, 18, offset: 12),
        ], centerImage: .none)

        let rectStamps: [Demo] = [
            multilinePlate(
                "ATELIER LUMIÈRE SAS\n12 Rue de la Paix · 75002 Paris\nSIREN 842 195 304 · RCS Paris\nTVA FR 48 842195304 · Code NAF 7022Z",
                caption: "Cachet SAS 58×22",
                font: .arial,
                color: .navy,
                boldHeader: true,
                mmSize: (58, 22),
                fontSize: 19
            ),
            multilinePlate(
                "SOLUTIONS HEXAGONE SARL\n48 Avenue Jean Jaurès · 69007 Lyon\nSIRET 842 195 304 00028\nCapital 50 000 € · RCS Lyon\nTVA FR 48 842195304 · APE 2025 : 62.01Y",
                caption: "Cachet APE 2025 60×33",
                font: .arial,
                color: .navy,
                boldHeader: true,
                mmSize: (60, 33),
                fontSize: 18
            ),
            multilinePlate(
                "BRABANT SERVICES SRL\nAvenue Louise 140 · 1050 Bruxelles\nBCE / BTW BE 0842.195.304\nRPM Bruxelles · +32 2 555 01 40",
                caption: "Belgique BCE 0XXX",
                font: .arial,
                color: .navy,
                boldHeader: true,
                mmSize: (58, 22),
                fontSize: 19
            ),
            multilinePlate(
                "NORD LOGISTIQUE SRL\nRue Royale 88 · 1000 Bruxelles\nBCE / BTW BE 1012.345.678\nRPM Bruxelles · +32 2 555 09 80",
                caption: "Belgique BCE 1XXX",
                font: .arial,
                color: .navy,
                boldHeader: true,
                mmSize: (58, 22),
                fontSize: 19
            ),
            multilinePlate(
                "GROUPE SAINT-LAURENT INC.\n1000 Rue de la Gauchetière O.\nMontréal (QC) H3B 4W5\nNEQ 1174892034 · TPS / TVQ",
                caption: "Québec Inc. 58×22",
                font: .arial,
                color: .navy,
                boldHeader: true,
                mmSize: (58, 22),
                fontSize: 19
            ),
            dateStamp("BON POUR ACCORD", date: sampleDateFR, footer: "Date & Signature : ____________", caption: "Bon pour accord", font: .arial, color: .navy, dateColor: .vermilion, mmSize: (55, 30)),
            dateStamp("REÇU LE", date: sampleDateFR, footer: "Service Comptabilité", caption: "Reçu le + Date", font: .arial, color: .navy, dateColor: .vermilion, mmSize: (49, 28)),
            dateStamp("PAYÉ LE", date: sampleDateFR, footer: "Virement / Chèque n° ______", caption: "Payé le + Date", font: .arial, color: .green, dateColor: .navy, mmSize: (49, 28)),
            tableStamp(
                "COMPTABILISÉ",
                rows: [
                    ("JOURNAL", "ACHATS"),
                    ("COMPTE", "606400"),
                    ("MONTANT HT", "1 200,00 €"),
                    ("TVA 20 %", "240,00 €"),
                    ("DATE SAISIE", sampleDateFR),
                    ("VISA", "L. Martin")
                ],
                caption: "Comptabilisé 60×40",
                font: .arial,
                color: .navy,
                dateColor: .vermilion,
                mmSize: (60, 40)
            ),
            multilinePlate(
                "CAMILLE MOREAU EI\nMicro-Entrepreneur\nTVA non applicable, art. 293 B du CGI\nSIRET 904 128 551 00014 · Nantes",
                caption: "Micro-Entrepreneur",
                font: .arial,
                color: .navy,
                boldHeader: true,
                mmSize: (58, 22),
                fontSize: 18
            ),
            multilinePlate(
                "ASSOCIATION HORIZON CULTURE\nAssociation Loi 1901 · RNA W751234567\n25 Rue des Écoles · 31000 Toulouse\nLe Président / La Trésorerie",
                caption: "Association Loi 1901",
                font: .arial,
                color: .navy,
                boldHeader: true,
                mmSize: (58, 22),
                fontSize: 18
            ),
            plate(["COPIE CONFORME"], caption: "Copie conforme", font: .arial, color: .navy),
            plate(["DUPLICATA"], caption: "Duplicata", font: .arial, color: .red),
            plate(["CONFIDENTIEL"], caption: "Confidentiel", font: .arial, color: .vermilion),
            plate(["URGENT"], caption: "Urgent", font: .arial, color: .red),
            plate(["PROJET"], caption: "Projet", font: .arial, color: .black),
            tableStamp(
                "RÉCEPTIONNÉ · CONTRÔLE",
                rows: [
                    ("Date", sampleDateFR),
                    ("Colis / Quantité", "____ / ____"),
                    ("État / Anomalie", "[ ] Conforme  [ ] Préciser :"),
                    ("Visa réception", "____________")
                ],
                caption: "Réceptionné 58×36",
                font: .arial,
                color: .navy,
                dateColor: .vermilion,
                mmSize: (58, 36)
            ),
            dateStamp("ACQUITTÉ", date: sampleDateFR, footer: "Mode : Virement / CB", caption: "Acquitté", font: .arial, color: .green, dateColor: .green, mmSize: (49, 28)),
            plate(["BON POUR EXÉCUTION (BPE)"], caption: "BPE", font: .arial, color: .red),
            plate(["PILON · SORTI DES COLLECTIONS"], caption: "Pilon", font: .arial, color: .black),
        ]

        var lmTitle = templateText("L.M.", .arial, 64)
        lmTitle.layout = .horizontal
        let initialSquare = Demo(
            seal: AnySeal(SquareSeal(color: .navy, lineWidth: 8, textContents: [.mainTitle: lmTitle])),
            caption: "Paraphe"
        )

        return [
            .round: [
                Demo(seal: AnySeal(roundCompany), caption: "Cachet Rond SAS"),
                Demo(seal: AnySeal(roundAgreement), caption: "Accord Rond"),
            ],
            .ellipse: [
                Demo(seal: AnySeal(ovalCompany), caption: "Cachet Ovale"),
            ],
            .square: [initialSquare],
            .rect: rectStamps,
        ]
    }

    private static func arabicSeals() -> [SealShape: [Demo]] {
        // 1. 企业公章（圆形 40mm / 椭圆形 50×30mm / 长方形 50×28mm）
        let roundBilingualKSA = RoundSeal(color: .navy, lineWidth: 8, textContents: [
            .mainTitle: templateText("شركة الأفق للتجارة ش.ذ.م.م", .geezaPro, 24),
            .subTitle: templateText("الرياض · السعودية\nRIYADH - K.S.A.\nC.R. 1010482910", .damascus, 16),
            .codeString: templateText("AL-OFOQ TRADING CO. L.L.C", .arial, 16),
        ], centerImage: .none, corporateInnerRing: true, doubleOuterRing: true, sideSeparator: "★", physicalWidthMm: 40, physicalHeightMm: 40)

        let roundBilingualUAE = RoundSeal(color: .blue, lineWidth: 8, textContents: [
            .mainTitle: templateText("شركة الخليج للحلول الذكية ش.ذ.م.م", .geezaPro, 22),
            .subTitle: templateText("دبي · الإمارات\nDUBAI - U.A.E.\nLic. No. 894210", .damascus, 16),
            .codeString: templateText("AL KHALEEJ SMART SOLUTIONS L.L.C", .arial, 15),
        ], centerImage: .none, corporateInnerRing: true, doubleOuterRing: true, sideSeparator: "•", physicalWidthMm: 40, physicalHeightMm: 40)

        let roundArabicCompany = RoundSeal(color: .navy, lineWidth: 9, textContents: [
            .mainTitle: templateText("شركة النور للمقاولات العامة", .geezaPro, 25),
            .subTitle: templateText("الإدارة العامة", .geezaPro, 26),
            .codeString: templateText("س.ت 1010592834", .damascus, 20),
        ], centerImage: .none, corporateInnerRing: true, sideSeparator: "★", physicalWidthMm: 40, physicalHeightMm: 40)

        let roundDateGregorian = RoundSeal(color: .black, lineWidth: 8, textContents: [
            .mainTitle: templateText("قسم المحاسبة", .damascus, 28),
            .dateString: templateText(sampleDateAR, .damascus, 26),
            .subTitle: templateText("مستلم", .geezaPro, 30),
        ], centerImage: .none, physicalWidthMm: 40, physicalHeightMm: 40)

        let roundDateHijri = RoundSeal(color: .green, lineWidth: 8, textContents: [
            .mainTitle: templateText("الشؤون الإدارية", .damascus, 26),
            .dateString: templateText(SealDateHelper.hijriDate(easternDigits: true), .damascus, 22),
            .subTitle: templateText("معتمد", .geezaPro, 30),
        ], centerImage: .none, physicalWidthMm: 40, physicalHeightMm: 40)

        let ovalBilingualCompany = EllipseSeal(color: .navy, lineWidth: 8, textContents: [
            .mainTitle: templateText("شركة الخليج للحلول الذكية ش.ذ.م.م", .geezaPro, 21, offset: 22),
            .subTitle: templateText("TRN: 100234567800003", .arial, 17, offset: -12),
            .codeString: templateText("AL KHALEEJ SMART SOLUTIONS L.L.C", .arial, 15, offset: 12),
        ], centerImage: .none, customAspectRatio: 50.0 / 30.0, sideSeparator: "★", physicalWidthMm: 50, physicalHeightMm: 30)

        let ovalTax = EllipseSeal(color: .navy, lineWidth: 8, textContents: [
            .mainTitle: templateText("شركة الأفق للتجارة المحدودة", .geezaPro, 22, offset: 22),
            .subTitle: templateText("الختم الضريبي", .geezaPro, 24, offset: -10),
            .codeString: templateText("VAT: 300123456700003", .arial, 17, offset: 12),
        ], centerImage: .none, customAspectRatio: 50.0 / 30.0, sideSeparator: "•", physicalWidthMm: 50, physicalHeightMm: 30)

        let ovalFinance = EllipseSeal(color: .blue, lineWidth: 8, textContents: [
            .mainTitle: templateText("مؤسسة الخليج للخدمات", .geezaPro, 23, offset: 22),
            .subTitle: templateText("الإدارة المالية", .geezaPro, 24, offset: -10),
            .codeString: templateText("دبي · الإمارات", .damascus, 18, offset: 12),
        ], centerImage: .none, customAspectRatio: 50.0 / 30.0, physicalWidthMm: 50, physicalHeightMm: 30)

        // 3. 个人职务与授权签字章
        var signTop = templateText("عن شركة الأفق للتجارة ش.ذ.م.م\nFor AL-OFOQ TRADING CO. L.L.C", .geezaPro, 21)
        signTop.layout = .horizontal
        signTop.isBold = true
        signTop.lineSpace = 4
        var signBottom = templateText("التوقيع المعتمد / Authorized Signature", .damascus, 18)
        signBottom.layout = .horizontal
        let signatureBar = Demo(
            seal: AnySeal(RectSeal(
                color: .navy,
                lineWidth: 4,
                textContents: [.mainTitle: signTop, .subTitle: signBottom],
                widthAspectHeight: 64.0 / 26.0,
                physicalWidthMm: 64,
                physicalHeightMm: 26,
                signatureLine: true
            )),
            caption: "ختم التوقيع المعتمد"
        )

        // 2. 完整 8 词标准阿英双语状态章（按 MENA 推荐默认印油色）
        let bilingualStatuses: [(ar: String, en: String, color: PickedColor)] = [
            ("مدفوع", "PAID", .red),
            ("مستلم", "RECEIVED", .navy),
            ("معتمد", "APPROVED", .green),
            ("أصل", "ORIGINAL", .navy),
            ("نسخة طبق الأصل", "TRUE COPY", .navy),
            ("عاجل", "URGENT", .red),
            ("سري", "CONFIDENTIAL", .red),
            ("ملغي", "CANCELLED", .red),
        ]
        let bilingualStatusStamps: [Demo] = bilingualStatuses.map { item in
            multilinePlate(
                "\(item.ar)\n\(item.en)",
                caption: "\(item.ar) / \(item.en)",
                font: .geezaPro,
                color: item.color,
                boldHeader: true,
                mmSize: (50, 22),
                fontSize: 24
            )
        }

        let rectStamps: [Demo] = [
            multilinePlate(
                "شركة الأفق للتجارة ش.ذ.م.م\nالرياض · المملكة العربية السعودية\nس.ت: 1010482910 · الرقم الضريبي: 300123456700003\nص.ب 12345 · هاتف: 011 456 7890",
                caption: "ختم شركة (السعودية 50×28)",
                font: .geezaPro,
                color: .navy,
                boldHeader: true,
                mmSize: (50, 28),
                fontSize: 18
            ),
            multilinePlate(
                "شركة الخليج للحلول الذكية ش.ذ.م.م\nAL KHALEEJ SMART SOLUTIONS L.L.C\nدبي · الإمارات · DMCC\nLic. No. 894210 · TRN: 100234567800003",
                caption: "ختم شركة (الإمارات 50×28)",
                font: .geezaPro,
                color: .blue,
                boldHeader: true,
                mmSize: (50, 28),
                fontSize: 17
            ),
            signatureBar,
            dateStamp("معتمد", date: SealDateHelper.dualGregorianHijri(), footer: "التوقيع: ____________", caption: "معتمد (ميلادي + هجري)", font: .damascus, color: .navy, dateColor: .vermilion, mmSize: (58, 30)),
            dateStamp("مستلم", date: sampleDateAR, footer: "المستلم: ____________", caption: "مستلم + تاريخ", font: .damascus, color: .navy, dateColor: .vermilion, mmSize: (52, 28)),
            dateStamp("مدفوع", date: sampleDateAR, footer: "نقداً / تحويل بنكي", caption: "مدفوع + تاريخ", font: .damascus, color: .red, dateColor: .navy, mmSize: (52, 28)),
            dateStamp("معتمد", date: SealDateHelper.hijriDate(easternDigits: true), footer: "التوقيع: ____________", caption: "معتمد + تاريخ هجري", font: .damascus, color: .green, dateColor: .navy, mmSize: (54, 28)),
        ] + bilingualStatusStamps + [
            tableStamp(
                "اعتماد الفواتير والمحاسبة",
                rows: [
                    ("رقم الحساب", "6140-00"),
                    ("مركز التكلفة", "FIN-201"),
                    ("المبلغ", "12,500 ر.س"),
                    ("الحالة", "معتمد"),
                    ("التاريخ", sampleDateAR)
                ],
                caption: "ختم المحاسبة الجدولي",
                font: .damascus,
                color: .navy,
                dateColor: .vermilion,
                mmSize: (64, 42)
            ),
            tableStamp(
                "المراجعة الفنية والهندسية",
                rows: [
                    ("المشروع", "البرج الشمالي - المرحلة ٢"),
                    ("رقم المخطط", "A-204 / Rev. 3"),
                    ("الحالة", "معتمد مع ملاحظات"),
                    ("المهندس", "م. خالد العتيبي"),
                    ("التاريخ", sampleDateAR)
                ],
                caption: "ختم المراجعة الهندسية",
                font: .damascus,
                color: .navy,
                dateColor: .vermilion,
                mmSize: (74, 48)
            ),
            tableStamp(
                "استلام المستودع",
                rows: [
                    ("تاريخ الاستلام", sampleDateAR),
                    ("الكمية / الطرود", "____ / ____"),
                    ("حالة الشحنة", "[ ] سليم   [ ] تالف"),
                    ("أمين المستودع", "____________")
                ],
                caption: "ختم استلام مستودع",
                font: .damascus,
                color: .navy,
                dateColor: .vermilion,
                mmSize: (64, 40)
            ),
            multilinePlate(
                "د. أحمد المنصور\nأخصائي طب باطني\nترخيص هيئة التخصصات: 12-R-45678\nعيادة الشفاء · الرياض",
                caption: "ختم طبيب / عيادة",
                font: .geezaPro,
                color: .blue,
                boldHeader: true,
                mmSize: (58, 24),
                fontSize: 18
            ),
            multilinePlate(
                "م. خالد العتيبي\nمهندس مدني استشاري\nعضوية الهيئة السعودية للمهندسين: 482910",
                caption: "ختم مهندس استشاري",
                font: .geezaPro,
                color: .navy,
                boldHeader: true,
                mmSize: (56, 22),
                fontSize: 18
            ),
            multilinePlate(
                "المحامي فهد الدوسري\nمستشار قانوني\nترخيص وزارة العدل: 41/2905",
                caption: "ختم محامي / مستشار",
                font: .geezaPro,
                color: .navy,
                boldHeader: true,
                mmSize: (56, 22),
                fontSize: 18
            ),
            multilinePlate(
                "أحمد المنصور\nالمدير العام · General Manager",
                caption: "ختم توقيع ومنصب",
                font: .diwanMishafi,
                color: .blue,
                boldHeader: false,
                mmSize: (52, 22),
                fontSize: 24
            ),
            plate(["مدفوع"], caption: "مدفوع", font: .geezaPro, color: .red),
            plate(["مستلم"], caption: "مستلم", font: .geezaPro, color: .navy),
            plate(["معتمد"], caption: "معتمد", font: .geezaPro, color: .green),
            plate(["أصل"], caption: "أصل", font: .geezaPro, color: .navy),
            plate(["نسخة طبق الأصل"], caption: "نسخة طبق الأصل", font: .geezaPro, color: .navy),
            plate(["عاجل"], caption: "عاجل", font: .geezaPro, color: .red),
            plate(["سري"], caption: "سري", font: .geezaPro, color: .red),
            plate(["مسودة"], caption: "مسودة", font: .geezaPro, color: .black),
            plate(["ملغي"], caption: "ملغي", font: .geezaPro, color: .red),
            multilinePlate(
                "من مكتبة\nأحمد المنصور",
                caption: "ختم مكتبة",
                font: .diwanMishafi,
                color: .black,
                boldHeader: false,
                mmSize: (45, 27),
                fontSize: 28
            ),
        ]

        // 5. 传统书法与方形章
        var squareNameTitle = templateText("أحمد المنصور", .diwanMishafi, 50)
        squareNameTitle.layout = .horizontal
        let personalSquare = Demo(
            seal: AnySeal(SquareSeal(color: .navy, lineWidth: 7, textContents: [.mainTitle: squareNameTitle])),
            caption: "ختم شخصي (خط)"
        )

        var squareCertifiedTitle = templateText("نسخة\nطبق الأصل", .geezaPro, 42)
        squareCertifiedTitle.layout = .horizontal
        squareCertifiedTitle.isBold = true
        let certifiedSquare = Demo(
            seal: AnySeal(SquareSeal(color: .navy, lineWidth: 7, textContents: [.mainTitle: squareCertifiedTitle])),
            caption: "طبق الأصل مربع"
        )

        // 4. 专业技术审批三角章
        let engineeringTriangle = TriangleSeal(color: .navy, lineWidth: 6, textContents: [
            .mainTitle: templateText("مراجعة فنية", .damascus, 28, offset: 0),
            .subTitle: templateText("معتمد", .geezaPro, 26, offset: 0),
            .detail: templateText("مكتب استشاري", .damascus, 20, offset: 0),
        ], isThirdSideUp: false, subType: .oneOneTwoAspect)

        let passTriangle = TriangleSeal(color: .blue, lineWidth: 6, textContents: [
            .mainTitle: templateText("مطابق", .damascus, 34, offset: 0),
            .subTitle: templateText("الجودة", .damascus, 24, offset: 0),
        ], isThirdSideUp: false, subType: .twoAspectOne)

        let voidTriangle = TriangleSeal(color: .red, lineWidth: 6, textContents: [
            .mainTitle: templateText("ملغي", .geezaPro, 48, offset: -16),
        ], isThirdSideUp: true, subType: .single)

        return [
            .round: [
                Demo(seal: AnySeal(roundBilingualKSA), caption: "ختم شركة ثنائي (السعودية)"),
                Demo(seal: AnySeal(roundBilingualUAE), caption: "ختم شركة ثنائي (الإمارات)"),
                Demo(seal: AnySeal(roundArabicCompany), caption: "ختم شركة دائري"),
                Demo(seal: AnySeal(roundDateGregorian), caption: "ختم تاريخ ميلادي"),
                Demo(seal: AnySeal(roundDateHijri), caption: "ختم تاريخ هجري"),
            ],
            .ellipse: [
                Demo(seal: AnySeal(ovalBilingualCompany), caption: "ختم بيضاوي ثنائي (50×30)"),
                Demo(seal: AnySeal(ovalTax), caption: "الختم الضريبي"),
                Demo(seal: AnySeal(ovalFinance), caption: "ختم الإدارة المالية"),
            ],
            .square: [personalSquare, certifiedSquare],
            .rect: rectStamps,
            .triangle: [
                Demo(seal: AnySeal(engineeringTriangle), caption: "اعتماد هندسي مثلث"),
                Demo(seal: AnySeal(passTriangle), caption: "مطابق للجودة"),
                Demo(seal: AnySeal(voidTriangle), caption: "ملغي"),
            ],
        ]
    }

    private static func sealScriptSquare(
        _ value: String,
        caption: String,
        carving: SealCarvingStyle,
        frame: SealFrameStyle,
        fontSize: CGFloat = 76
    ) -> Demo {
        var title = TextConfig(
            content: value,
            font: .sealScript,
            fontSize: fontSize,
            fontSizeRange: .init(min: 36, max: 120, theStep: 1),
            offset: 0,
            offsetRange: .init(min: -20, max: 20, theStep: 1),
            wordSpace: 0,
            lineSpace: 0
        )
        title.layout = .columns
        return Demo(
            seal: AnySeal(SquareSeal(
                color: .vermilion,
                lineWidth: carving == .yin ? 5 : 6,
                textContents: [.mainTitle: title],
                carvingStyle: carving,
                frameStyle: frame,
                distressed: true
            )),
            caption: caption
        )
    }

    private static func sealScriptLeisureRect(
        _ value: String,
        caption: String,
        carving: SealCarvingStyle,
        frame: SealFrameStyle,
        font: PickedFont = .sealScript
    ) -> Demo {
        var title = TextConfig(
            content: value,
            font: font,
            fontSize: 74,
            fontSizeRange: .init(min: 30, max: 110, theStep: 1),
            offset: 0,
            offsetRange: .init(min: -20, max: 20, theStep: 1),
            wordSpace: 0,
            lineSpace: 2
        )
        title.layout = .vertical
        return Demo(
            seal: AnySeal(RectSeal(
                color: .vermilion,
                lineWidth: 5,
                textContents: [.mainTitle: title],
                widthAspectHeight: value.count <= 2 ? 0.48 : 0.40,
                carvingStyle: carving,
                frameStyle: frame,
                distressed: true
            )),
            caption: caption
        )
    }

    private static func guofengArtSquare(
        _ value: String,
        caption: String,
        carving: SealCarvingStyle,
        motif: SealArtMotif,
        organic: Bool,
        fontSize: CGFloat = 78
    ) -> Demo {
        var title = TextConfig(
            content: value,
            font: .sealScript,
            fontSize: fontSize,
            fontSizeRange: .init(min: 36, max: 140, theStep: 1),
            offset: 0,
            offsetRange: .init(min: -20, max: 20, theStep: 1),
            wordSpace: 0,
            lineSpace: 0
        )
        title.layout = .columns
        return Demo(
            seal: AnySeal(SquareSeal(
                color: .vermilion,
                lineWidth: 5,
                textContents: [.mainTitle: title],
                carvingStyle: carving,
                frameStyle: .single,
                organicFrame: organic,
                artMotif: motif,
                distressed: true,
                distressedWear: 58,
                distressedScratch: 22,
                distressedSmudge: 45
            )),
            caption: caption
        )
    }

    private static func guofengArtRect(
        _ value: String,
        caption: String,
        carving: SealCarvingStyle,
        motif: SealArtMotif,
        organic: Bool
    ) -> Demo {
        var title = TextConfig(
            content: value,
            font: .sealScript,
            fontSize: value.count == 1 ? 94 : 68,
            fontSizeRange: .init(min: 30, max: 120, theStep: 1),
            offset: 0,
            offsetRange: .init(min: -20, max: 20, theStep: 1),
            wordSpace: 0,
            lineSpace: 2
        )
        title.layout = .vertical
        return Demo(
            seal: AnySeal(RectSeal(
                color: .vermilion,
                lineWidth: 5,
                textContents: [.mainTitle: title],
                widthAspectHeight: value.count == 1 ? 0.56 : 0.44,
                carvingStyle: carving,
                frameStyle: .single,
                organicFrame: organic,
                artMotif: motif,
                distressed: true,
                distressedWear: 58,
                distressedScratch: 22,
                distressedSmudge: 45
            )),
            caption: caption
        )
    }

    private static func sealScriptRound(
        _ value: String,
        caption: String,
        carving: SealCarvingStyle,
        layout: SealTextLayout = .vertical
    ) -> Demo {
        var title = templateText(value, .sealScript, value.count <= 2 ? 84 : 68)
        title.layout = layout
        return Demo(
            seal: AnySeal(RoundSeal(
                color: .vermilion,
                lineWidth: 8,
                textContents: [.mainTitle: title],
                centerImage: .none,
                verticalName: layout == .vertical,
                faceDiameter: 240,
                carvingStyle: carving,
                distressed: true
            )),
            caption: caption
        )
    }

    private static func templateText(_ value: String, _ font: PickedFont, _ size: CGFloat, offset: CGFloat = 0) -> TextConfig {
        TextConfig(content: value, font: font, fontSize: size,
                   fontSizeRange: .init(min: 18, max: 100, theStep: 1), offset: offset,
                   offsetRange: .init(min: -50, max: 50, theStep: 1))
    }

    private static let sampleDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy.MM.dd"
        return formatter
    }()

    private static var sampleDate: String {
        sampleDateFormatter.string(from: Date())
    }

    private static let deDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "dd.MM.yyyy"
        return formatter
    }()

    private static let frDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "dd/MM/yyyy"
        return formatter
    }()

    private static let enDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "MMM dd yyyy"
        return formatter
    }()

    private static var sampleDateDE: String {
        deDateFormatter.string(from: Date())
    }

    private static var sampleDateFR: String {
        frDateFormatter.string(from: Date())
    }

    private static var sampleDateEN: String {
        enDateFormatter.string(from: Date()).uppercased()
    }

    private static var sampleDateAR: String {
        SealDateHelper.arDate()
    }

    private static var sampleDateHijri: String {
        SealDateHelper.hijriDate()
    }

    private static func tableStamp(_ header: String, rows: [(String, String)], caption: String,
                                   font: PickedFont, color: PickedColor, dateColor: PickedColor? = nil,
                                   mmSize: (CGFloat, CGFloat)) -> Demo {
        var headerCfg = templateText(header, font, 28)
        headerCfg.layout = .horizontal
        headerCfg.isBold = true
        let fields: [SealContentType: TextConfig] = [.mainTitle: headerCfg]
        let tableRows = rows.map { SealTableRow(label: $0.0, value: $0.1) }
        let ratio = mmSize.0 / max(1, mmSize.1)
        return Demo(
            seal: AnySeal(RectSeal(
                color: color,
                lineWidth: 3.5,
                textContents: fields,
                widthAspectHeight: ratio,
                distressed: true,
                tableRows: tableRows,
                tableDateColor: dateColor,
                physicalWidthMm: mmSize.0,
                physicalHeightMm: mmSize.1
            )),
            caption: caption
        )
    }

    private static func multilinePlate(_ text: String, caption: String, font: PickedFont, color: PickedColor,
                                       boldHeader: Bool = true, mmSize: (CGFloat, CGFloat), fontSize: CGFloat = 20) -> Demo {
        var cfg = templateText(text, font, fontSize)
        cfg.layout = .horizontal
        cfg.isBold = boldHeader
        cfg.lineSpace = 4
        let ratio = mmSize.0 / max(1, mmSize.1)
        return Demo(
            seal: AnySeal(RectSeal(
                color: color,
                lineWidth: 3.5,
                textContents: [.mainTitle: cfg],
                widthAspectHeight: ratio,
                distressed: true,
                physicalWidthMm: mmSize.0,
                physicalHeightMm: mmSize.1
            )),
            caption: caption
        )
    }

    private static func dateStamp(_ header: String, date: String, footer: String?, caption: String,
                                  font: PickedFont, color: PickedColor, dateColor: PickedColor? = .vermilion,
                                  mmSize: (CGFloat, CGFloat), serialPrefix: String? = nil) -> Demo {
        var topCfg = templateText(header, font, 30)
        topCfg.layout = .horizontal
        topCfg.isBold = true
        var dateCfg = templateText(date, font, 28)
        dateCfg.layout = .horizontal
        dateCfg.isBold = true
        dateCfg.color = dateColor
        var fields: [SealContentType: TextConfig] = [
            .mainTitle: topCfg,
            .dateString: dateCfg
        ]
        if let footer, !footer.isEmpty {
            var subCfg = templateText(footer, font, 20)
            subCfg.layout = .horizontal
            fields[.subTitle] = subCfg
        }
        let ratio = mmSize.0 / max(1, mmSize.1)
        return Demo(
            seal: AnySeal(RectSeal(
                color: color,
                lineWidth: 3.5,
                textContents: fields,
                widthAspectHeight: ratio,
                distressed: true,
                dateBand: true,
                physicalWidthMm: mmSize.0,
                physicalHeightMm: mmSize.1,
                serialPrefix: serialPrefix,
                serialNumber: serialPrefix != nil ? 1 : nil,
                serialDigits: serialPrefix != nil ? 4 : nil
            )),
            caption: caption
        )
    }

    private static func plate(_ lines: [String], caption: String, font: PickedFont, color: PickedColor,
                              layout: SealTextLayout = .horizontal) -> Demo {
        let keys: [SealContentType] = [.mainTitle, .subTitle, .detail]
        var fields: [SealContentType: TextConfig] = [:]
        for (key, line) in zip(keys, lines) {
            var title = templateText(line, font, lines.count == 1 ? 45 : 26)
            title.layout = layout
            fields[key] = title
        }
        let ratio: CGFloat = layout == .vertical ? 0.34 : (lines.count == 1 ? 2.9 : 1.75)
        return Demo(seal: AnySeal(RectSeal(color: color, lineWidth: 4, textContents: fields,
                                           widthAspectHeight: ratio)), caption: caption)
    }

    private static func officeSeals(names: [String], company: String, squareTitles: [String],
                                    departments: [String], statuses: [String], inspection: String,
                                    nameFont: PickedFont, officeFont: PickedFont,
                                    squareLayout: SealTextLayout, ink: PickedColor) -> [SealShape: [Demo]] {
        let personal = names.map { name in
            Demo(seal: AnySeal(RoundSeal(color: ink, lineWidth: 8, textContents: [
                .mainTitle: templateText(name, nameFont, name.count == 2 ? 92 : 70)
            ], centerImage: .none, verticalName: true)))
        }
        let squareFont: PickedFont = squareLayout == .rows ? .koreanMyeongjo : nameFont
        let squares = squareTitles.map { value in
            var title = templateText(value, squareFont, 76)
            title.layout = squareLayout
            let caption: String? = value == "한빛재단직인" ? "직인" : value == "한빛교육원장인" ? "직인" : nil
            return Demo(seal: AnySeal(SquareSeal(color: ink, lineWidth: 6, textContents: [.mainTitle: title])), caption: caption)
        }
        let ovals = departments.map { department in
            Demo(seal: AnySeal(EllipseSeal(color: ink, lineWidth: 6, textContents: [
                .mainTitle: templateText(company, officeFont, 34, offset: 25),
                .subTitle: templateText(department, officeFont, 45, offset: -12)
            ], centerImage: .none)))
        }
        let rectangles = statuses.map { status in
            var title = templateText(status, officeFont, 46)
            title.layout = .horizontal
            let ratio: CGFloat = status.count > 3 ? 3.0 : 2.25
            return Demo(seal: AnySeal(RectSeal(color: ink, lineWidth: status == "至急" ? 10 : 5, textContents: [.mainTitle: title],
                                               widthAspectHeight: ratio)))
        }
        var receipt = RoundSeal(color: ink, lineWidth: 6, textContents: [
            .mainTitle: templateText(company, nameFont, 30),
            .subTitle: templateText(statuses[1], officeFont, 54)
        ], centerImage: .none)
        receipt.textContents[.mainTitle]?.layout = .horizontal
        let inspectionSeal = TriangleSeal(color: ink, lineWidth: 5, textContents: [
            .mainTitle: templateText(inspection, officeFont, 52, offset: 25)
        ], isThirdSideUp: false, subType: .single)
        return [.round: personal + [Demo(seal: AnySeal(receipt))], .square: squares, .ellipse: ovals,
                .rect: rectangles, .triangle: [Demo(seal: AnySeal(inspectionSeal))]]
    }

    private static func chineseSeals(font chineseFont: PickedFont, traditional: Bool) -> [SealShape: [Demo]] { [
        .round:[
            Demo(seal:AnySeal(RoundSeal.init(color: .red, lineWidth: 10, textContents: [
                
                .mainTitle: .init(content: "超级酷炫科技有限公司".localized(), font: chineseFont, fontSize: 35, fontSizeRange: .init(min: 20, max: 100, theStep: 1), offset: 35, offsetRange: .init(min: 0, max: 70, theStep: 1),wordSpace: 8),
                .subTitle: .init(content: "合同专用章".localized(), font: chineseFont, fontSize: 30, fontSizeRange: .init(min: 20, max: 60, theStep: 1), offset: 40, offsetRange: .init(min: 10, max: 100, theStep: 1)),
                .codeString:.init(content: "1234567890102", font: .arial, fontSize: 25, fontSizeRange: .init(min: 10, max: 40, theStep: 1), offset: 5, offsetRange: .init(min: 0, max: 50, theStep: 1))
            ], centerImage: .init(image: .star, side: 50, offset: 0)))),
            
            Demo(seal:AnySeal(RoundSeal.init(color: .red, lineWidth: 10, textContents: [
                
                .mainTitle: .init(content: "超级酷炫科技有限公司".localized(), font: chineseFont, fontSize: 35, fontSizeRange: .init(min: 20, max: 100, theStep: 1), offset: 35, offsetRange: .init(min: 0, max: 70, theStep: 1),wordSpace: 8),
                .subTitle: .init(content: "合同专用章".localized(), font: chineseFont, fontSize: 30, fontSizeRange: .init(min: 20, max: 60, theStep: 1), offset: 40, offsetRange: .init(min: 10, max: 100, theStep: 1)),
            ], centerImage: .init(image: .star, side: 50, offset: 0)))),
            
            Demo(seal: AnySeal(RoundSeal.init(color: .red, lineWidth: 10, textContents: [
                
                .mainTitle: .init(content: "超级酷炫科技有限公司".localized(), font: chineseFont, fontSize: 35, fontSizeRange: .init(min: 20, max: 100, theStep: 1), offset: 35, offsetRange: .init(min: 0, max: 70, theStep: 1),wordSpace: 8),
                .codeString:.init(content: "1234567890102", font: .arial, fontSize: 25, fontSizeRange: .init(min: 10, max: 40, theStep: 1), offset: 5, offsetRange: .init(min: 0, max: 50, theStep: 1))
            ], centerImage: .init(image: .star, side: 50, offset: 0)))),
            
            Demo(seal:AnySeal(RoundSeal.init(color: .red, lineWidth: 10, textContents: [
                
                .mainTitle: .init(content: "超级酷炫科技有限公司".localized(), font: chineseFont, fontSize: 35, fontSizeRange: .init(min: 20, max: 100, theStep: 1), offset: 35, offsetRange: .init(min: 0, max: 70, theStep: 1),wordSpace: 8),
                
            ], centerImage: .init(image: .star, side: 50, offset: 0)))),

            // 中英文公章 / 中英文合同章 / 中英文双圈公章
            Demo(seal: AnySeal(RoundSeal(
                color: .red,
                lineWidth: 8,
                textContents: [
                    .mainTitle: .init(content: "SUPER COOL INTERNATIONAL TRADING CO., LTD.", font: .arial, fontSize: 21, fontSizeRange: .init(min: 14, max: 40, theStep: 1), offset: 0, offsetRange: .init(min: -20, max: 30, theStep: 1), wordSpace: 1),
                    .detail: .init(content: traditional ? "超級酷炫國際貿易有限公司" : "超级酷炫国际贸易有限公司", font: chineseFont, fontSize: 25, fontSizeRange: .init(min: 16, max: 45, theStep: 1), offset: 0, offsetRange: .init(min: -20, max: 30, theStep: 1), wordSpace: 3),
                ],
                centerImage: .init(image: .star, side: 46, offset: 0),
                bilingualRing: true
            )), caption: traditional ? "中英文公章" : "中英文公章"),

            Demo(seal: AnySeal(RoundSeal(
                color: .red,
                lineWidth: 8,
                textContents: [
                    .mainTitle: .init(content: "SUPER COOL TECHNOLOGY CO., LTD.", font: .arial, fontSize: 22, fontSizeRange: .init(min: 14, max: 40, theStep: 1), offset: 0, offsetRange: .init(min: -20, max: 30, theStep: 1), wordSpace: 2),
                    .detail: .init(content: traditional ? "超級酷炫科技有限公司" : "超级酷炫科技有限公司", font: chineseFont, fontSize: 25, fontSizeRange: .init(min: 16, max: 45, theStep: 1), offset: 0, offsetRange: .init(min: -20, max: 30, theStep: 1), wordSpace: 3),
                    .subTitle: .init(content: traditional ? "合約專用章" : "合同专用章", font: chineseFont, fontSize: 22, fontSizeRange: .init(min: 14, max: 40, theStep: 1), offset: 20, offsetRange: .init(min: 0, max: 50, theStep: 1)),
                ],
                centerImage: .init(image: .star, side: 42, offset: 0),
                bilingualRing: true
            )), caption: traditional ? "中英文合約章" : "中英文合同章"),

            Demo(seal: AnySeal(RoundSeal(
                color: .red,
                lineWidth: 7,
                textContents: [
                    .mainTitle: .init(content: "SUPER COOL POWER EQUIPMENT CO., LTD.", font: .arial, fontSize: 21, fontSizeRange: .init(min: 14, max: 40, theStep: 1), offset: 0, offsetRange: .init(min: -20, max: 30, theStep: 1), wordSpace: 1),
                    .detail: .init(content: traditional ? "超級酷炫動力設備有限公司" : "超级酷炫动力设备有限公司", font: chineseFont, fontSize: 24, fontSizeRange: .init(min: 16, max: 45, theStep: 1), offset: 0, offsetRange: .init(min: -20, max: 30, theStep: 1), wordSpace: 2),
                ],
                centerImage: .none,
                bilingualRing: true,
                borderStyle: .doubleRing,
                doubleOuterRing: true
            )), caption: traditional ? "中英文雙圈章" : "中英文双圈章"),

            // 异形外观印章（波浪花边 / 锯齿徽章 / 星环花边 / 双圈斜幅 / 八角异形）
            Demo(seal: AnySeal(RoundSeal(
                color: .blue,
                lineWidth: 8,
                textContents: [
                    .mainTitle: .init(content: "PATENTED  PATENTED", font: .arial, fontSize: 22, fontSizeRange: .init(min: 14, max: 40, theStep: 1), offset: 0, offsetRange: .init(min: -20, max: 30, theStep: 1)),
                    .subTitle: .init(content: "PATENTED", font: .arial, fontSize: 44, fontSizeRange: .init(min: 20, max: 64, theStep: 1), offset: 0, offsetRange: .init(min: -20, max: 20, theStep: 1), isBold: true),
                    .codeString: .init(content: "PATENTED  PATENTED", font: .arial, fontSize: 22, fontSizeRange: .init(min: 14, max: 40, theStep: 1), offset: 0, offsetRange: .init(min: -20, max: 30, theStep: 1)),
                ],
                centerImage: .none,
                borderStyle: .scalloped,
                bannerStyle: .tilted,
                distressed: true
            )), caption: traditional ? "波浪花邊章" : "波浪花边章"),

            Demo(seal: AnySeal(RoundSeal(
                color: .red,
                lineWidth: 8,
                textContents: [
                    .mainTitle: .init(content: "QUALITY CONTROL", font: .arial, fontSize: 22, fontSizeRange: .init(min: 14, max: 40, theStep: 1), offset: 0, offsetRange: .init(min: -20, max: 30, theStep: 1)),
                    .subTitle: .init(content: "CERTIFIED", font: .arial, fontSize: 42, fontSizeRange: .init(min: 20, max: 64, theStep: 1), offset: 0, offsetRange: .init(min: -20, max: 20, theStep: 1), isBold: true),
                    .codeString: .init(content: "QUALITY CONTROL", font: .arial, fontSize: 22, fontSizeRange: .init(min: 14, max: 40, theStep: 1), offset: 0, offsetRange: .init(min: -20, max: 30, theStep: 1)),
                ],
                centerImage: .init(image: .crown, side: 38, offset: 0),
                borderStyle: .serrated,
                bannerStyle: .horizontal,
                bannerVariant: .solidFill,
                distressed: true
            )), caption: traditional ? "鋸齒認證章" : "锯齿认证章"),

            Demo(seal: AnySeal(RoundSeal(
                color: .red,
                lineWidth: 8,
                textContents: [
                    .subTitle: .init(content: traditional ? "此文件已失效" : "此文件已失效", font: chineseFont, fontSize: 40, fontSizeRange: .init(min: 20, max: 64, theStep: 1), offset: 0, offsetRange: .init(min: -20, max: 20, theStep: 1), isBold: true),
                ],
                centerImage: .none,
                borderStyle: .doubleRing,
                bannerStyle: .tilted,
                bannerVariant: .doubleLine,
                distressed: true,
                doubleOuterRing: true
            )), caption: traditional ? "雙圈斜幅失效章" : "双圈斜幅失效章"),

            Demo(seal: AnySeal(RoundSeal(
                color: .red,
                lineWidth: 8,
                textContents: [
                    .mainTitle: .init(content: "INCREASE  INCREASE", font: .arial, fontSize: 22, fontSizeRange: .init(min: 14, max: 40, theStep: 1), offset: 0, offsetRange: .init(min: -20, max: 30, theStep: 1)),
                    .subTitle: .init(content: "INCREASE", font: .arial, fontSize: 44, fontSizeRange: .init(min: 20, max: 64, theStep: 1), offset: 0, offsetRange: .init(min: -20, max: 20, theStep: 1), isBold: true),
                    .codeString: .init(content: "INCREASE  INCREASE", font: .arial, fontSize: 22, fontSizeRange: .init(min: 14, max: 40, theStep: 1), offset: 0, offsetRange: .init(min: -20, max: 30, theStep: 1)),
                ],
                centerImage: .none,
                borderStyle: .starRing,
                bannerStyle: .tilted,
                bannerVariant: .borderless,
                distressed: true
            )), caption: traditional ? "星環異形章" : "星环异形章"),

            Demo(seal: AnySeal(RoundSeal(
                color: .navy,
                lineWidth: 8,
                textContents: [
                    .mainTitle: .init(content: traditional ? "超級酷炫科技有限公司" : "超级酷炫科技有限公司", font: chineseFont, fontSize: 28, fontSizeRange: .init(min: 20, max: 60, theStep: 1), offset: 44, offsetRange: .init(min: 0, max: 70, theStep: 1), wordSpace: 3),
                    .subTitle: .init(content: traditional ? "審核專用章" : "审核专用章", font: chineseFont, fontSize: 26, fontSizeRange: .init(min: 16, max: 50, theStep: 1), offset: 40, offsetRange: .init(min: 10, max: 100, theStep: 1), isBold: true),
                ],
                centerImage: .init(image: .star, side: 46, offset: 0),
                borderStyle: .octagon
            )), caption: traditional ? "八角異形章" : "八角异形章"),

            Demo(seal: AnySeal(RoundSeal(
                color: .navy,
                lineWidth: 8,
                textContents: [
                    .mainTitle: .init(content: traditional ? "超級酷炫科技有限公司" : "超级酷炫科技有限公司", font: chineseFont, fontSize: 26, fontSizeRange: .init(min: 18, max: 54, theStep: 1), offset: 46, offsetRange: .init(min: 0, max: 70, theStep: 1), wordSpace: 2),
                    .subTitle: .init(content: "TECH CERTIFIED", font: .arial, fontSize: 22, fontSizeRange: .init(min: 14, max: 42, theStep: 1), offset: 40, offsetRange: .init(min: 10, max: 100, theStep: 1), isBold: true),
                ],
                centerImage: .init(image: .gear, side: 44, offset: 0),
                borderStyle: .hexagon
            )), caption: traditional ? "六邊形徽章" : "六边形徽章"),

            Demo(seal: AnySeal(RoundSeal(
                color: .green,
                lineWidth: 8,
                textContents: [
                    .subTitle: .init(content: traditional ? "出廠檢驗合格" : "出厂检验合格", font: chineseFont, fontSize: 34, fontSizeRange: .init(min: 18, max: 56, theStep: 1), offset: 0, offsetRange: .init(min: -20, max: 20, theStep: 1), isBold: true),
                ],
                centerImage: .init(image: .shieldCheck, side: 38, offset: 0),
                borderStyle: .diamond,
                bannerStyle: .horizontal,
                bannerVariant: .doubleLine
            )), caption: traditional ? "菱形質檢章" : "菱形质检章"),

            Demo(seal: AnySeal(RoundSeal(
                color: .navy,
                lineWidth: 8,
                textContents: [
                    .mainTitle: .init(content: "QUALITY ASSURANCE", font: .arial, fontSize: 19, fontSizeRange: .init(min: 12, max: 36, theStep: 1), offset: 0, offsetRange: .init(min: -20, max: 20, theStep: 1)),
                    .subTitle: .init(content: traditional ? "品牌授權認證" : "品牌授权认证", font: chineseFont, fontSize: 34, fontSizeRange: .init(min: 18, max: 56, theStep: 1), offset: 0, offsetRange: .init(min: -20, max: 20, theStep: 1), isBold: true),
                ],
                centerImage: .init(image: .shieldCheck, side: 38, offset: 0),
                borderStyle: .shield,
                bannerStyle: .horizontal,
                bannerVariant: .solidFill
            )), caption: traditional ? "盾牌認證章" : "盾牌认证章"),

            Demo(seal: AnySeal(RoundSeal(
                color: .red,
                lineWidth: 8,
                textContents: [
                    .mainTitle: .init(content: "SUPER COOL FINANCE DEPT. CO., LTD.", font: .arial, fontSize: 21, fontSizeRange: .init(min: 14, max: 40, theStep: 1), offset: 0, offsetRange: .init(min: -20, max: 30, theStep: 1), wordSpace: 1),
                    .detail: .init(content: traditional ? "超級酷炫科技有限公司" : "超级酷炫科技有限公司", font: chineseFont, fontSize: 25, fontSizeRange: .init(min: 16, max: 45, theStep: 1), offset: 0, offsetRange: .init(min: -20, max: 30, theStep: 1), wordSpace: 3),
                    .subTitle: .init(content: traditional ? "財務專用章" : "财务专用章", font: chineseFont, fontSize: 22, fontSizeRange: .init(min: 14, max: 40, theStep: 1), offset: 20, offsetRange: .init(min: 0, max: 50, theStep: 1), isBold: true),
                ],
                centerImage: .init(image: .star, side: 42, offset: 0),
                bilingualRing: true
            )), caption: traditional ? "中英文財務章" : "中英文财务章"),

            sealScriptRound(traditional ? "清風" : "清风", caption: traditional ? "圓形閒章" : "圆形闲章", carving: .yang),
            sealScriptRound("吉祥", caption: traditional ? "白文圓章" : "白文圆章", carving: .yin),
            
        ],
        .rect:[
            Demo(seal: AnySeal(RectSeal.init(color: .red, lineWidth: 5, textContents: [
                
                .mainTitle: .init(content: "某某某".localized(), font: chineseFont, fontSize: 51, fontSizeRange: .init(min: 20, max: 80, theStep: 1), offset: 6, offsetRange: .init(min: 0, max: 20, theStep: 1),lineSpace: 0),
                
            ], widthAspectHeight: 2.6))),
            
            Demo(seal: AnySeal(RectSeal.init(color: .red, lineWidth: 5, textContents: [
                
                .mainTitle: .init(content: "某某某".localized(), font: chineseFont, fontSize: 48, fontSizeRange: .init(min: 20, max: 60, theStep: 1), offset: 10, offsetRange: .init(min: 0, max: 20, theStep: 1),lineSpace: 5),
                
                .codeString:.init(content: "电话:1234567890102".localized(), font: .arial, fontSize: 18, fontSizeRange: .init(min: 10, max: 40, theStep: 1), offset: 5, offsetRange: .init(min: 0, max: 50, theStep: 1),wordSpace: 0,lineSpace: 0)
                
            ], widthAspectHeight:2.5))),
            
            Demo(seal:AnySeal(RectSeal.init(color: .red, lineWidth: 5, textContents: [
                
                .mainTitle: .init(content: "超级酷炫科技有限公司财务专用章".localized(), font: chineseFont, fontSize: 34, fontSizeRange: .init(min: 20, max: 100, theStep: 1), offset: 1, offsetRange: .init(min: 0, max: 30, theStep: 1),wordSpace: 3,lineSpace: 2),
                
            ], widthAspectHeight: 2.0/3.0))),
            
            Demo(seal:AnySeal(RectSeal.init(color: .red, lineWidth: 5, textContents: [
                
                .mainTitle: .init(content: "超级酷炫科技有限公司财务专用章".localized(), font: chineseFont, fontSize: 30, fontSizeRange: .init(min: 20, max: 100, theStep: 1), offset: 2, offsetRange: .init(min: 0, max: 30, theStep: 1),wordSpace: 3,lineSpace: 2),
                .codeString:.init(content: "1234567890102", font: .arial, fontSize: 16, fontSizeRange: .init(min: 10, max: 40, theStep: 1), offset: 2, offsetRange: .init(min: 0, max: 50, theStep: 1),wordSpace: 0)
                
            ], widthAspectHeight: 2.0/3.0))),

            sealScriptLeisureRect(traditional ? "清風" : "清风", caption: "引首白文", carving: .yin, frame: .outerBorder),
            sealScriptLeisureRect("得大自在", caption: traditional ? "引首閒章" : "引首闲章", carving: .yang, frame: .single),
            guofengArtRect("竹", caption: traditional ? "國風竹石章" : "国风竹石章", carving: .yin, motif: .bamboo, organic: true),
            guofengArtRect("梅", caption: traditional ? "國風寒梅章" : "国风寒梅章", carving: .yin, motif: .plum, organic: true),
            guofengArtRect(traditional ? "花好月圓" : "花好月圆", caption: traditional ? "國風祥雲章" : "国风祥云章", carving: .yin, motif: .cloud, organic: true),
            tableStamp(
                traditional ? "工程竣工圖" : "竣工图",
                rows: [
                    (traditional ? "承造廠商" : "施工单位", traditional ? "晨光營造股份有限公司" : "超级酷炫科技有限公司"),
                    (traditional ? "編製人 / 技師" : "编制人 / 技术负责人", traditional ? "陳工程師 / 林技師" : "张工 / 李工"),
                    (traditional ? "監造工程師" : "监理工程师", traditional ? "黃技師" : "王工"),
                    (traditional ? "竣工日期" : "竣工日期", "2026.12.10")
                ],
                caption: traditional ? "工程竣工圖章" : "竣工图章",
                font: chineseFont,
                color: .red,
                dateColor: .red,
                mmSize: (80, 50)
            ),
            tableStamp(
                traditional ? "圖說送審專用章" : "图纸报审专用章",
                rows: [
                    (traditional ? "設計單位" : "设计单位", traditional ? "晨光工程顧問有限公司" : "超级酷炫科技有限公司"),
                    (traditional ? "登記字號" : "资质等级", traditional ? "甲級工程顧問" : "建筑工程甲级"),
                    (traditional ? "證書編號" : "证书编号", "A142008812"),
                    (traditional ? "有效期限" : "有效期", "2028.12.31")
                ],
                caption: traditional ? "圖說送審專用章" : "图纸报审专用章",
                font: chineseFont,
                color: .navy,
                dateColor: .navy,
                mmSize: (70, 49)
            ),
            dateStamp(traditional ? "驗收簽收" : "验收入库", date: "2026.12.10", footer: traditional ? "點收人員：________" : "仓管复核：________", caption: traditional ? "貨運驗收簽收章" : "出入库核验章", font: chineseFont, color: .navy, dateColor: .red, mmSize: (49, 28)),
            plate([traditional ? "現金收訖" : "现金收讫"], caption: traditional ? "現金收訖" : "现金收讫", font: chineseFont, color: .red),
            plate([traditional ? "已報銷" : "已报销"], caption: traditional ? "已報銷" : "已报销", font: chineseFont, color: .green),
            plate([traditional ? "註銷 · 已剔除" : "注销 · 已剔旧"], caption: traditional ? "圖書註銷章" : "图书注销章", font: chineseFont, color: .black),
            
        ],
        .square:[
            sealScriptSquare(traditional ? "清風閣藏" : "清风阁藏", caption: traditional ? "藏書印" : "藏书章", carving: .yang, frame: .outerBorder),
            Demo(seal:AnySeal(SquareSeal.init(color: .red, lineWidth: 5, textContents: [
                
                .mainTitle: .init(content: "某某某印".localized(), font: chineseFont, fontSize: 78, fontSizeRange: .init(min: 40, max: 150, theStep: 1), offset: 6, offsetRange: .init(min: 0, max: 20, theStep: 1),wordSpace: 0,lineSpace: 0),
                
            ]))),
            
            Demo(seal:AnySeal(SquareSeal.init(color: .red, lineWidth: 5, textContents: [
                
                .mainTitle: .init(content: "某某某印".localized(), font: chineseFont, fontSize: 70, fontSizeRange: .init(min: 40, max: 150, theStep: 1), offset: 4, offsetRange: .init(min: 0, max: 20, theStep: 1),wordSpace: 0,lineSpace: 0),
                
                .codeString:.init(content: "1234567890102", font: .arial, fontSize: 24, fontSizeRange: .init(min: 10, max: 40, theStep: 1), offset: 0, offsetRange: .init(min: 0, max: 50, theStep: 1),wordSpace: 0,lineSpace: 0)
                
            ]))),

            // 商务/个人私章（篆体朱文、白文、三字姓名、商行方章）
            sealScriptSquare(traditional ? "陳明之印" : "陈明之印", caption: traditional ? "篆體朱文" : "篆体朱文", carving: .yang, frame: .single),
            sealScriptSquare(traditional ? "林清風印" : "林清风印", caption: traditional ? "篆體白文" : "篆体白文", carving: .yin, frame: .outerBorder),
            sealScriptSquare(traditional ? "沈文淵" : "沈文渊", caption: "三字名章", carving: .yin, frame: .single),
            sealScriptSquare(traditional ? "明遠商行之印" : "明远商行之印", caption: "商行方章", carving: .yang, frame: .outerBorder, fontSize: 68),
            // 国风/书画落款（古印界格、吉语白文、朱文落款）
            sealScriptSquare(traditional ? "書畫珍賞印" : "书画珍赏印", caption: "古印界格", carving: .yin, frame: .grid, fontSize: 72),
            sealScriptSquare("吉祥如意", caption: traditional ? "吉語白文" : "吉语白文", carving: .yin, frame: .grid),
            sealScriptSquare(traditional ? "靜觀自得" : "静观自得", caption: traditional ? "書畫落款" : "书画落款", carving: .yang, frame: .outerBorder),
            guofengArtSquare("春夏秋冬", caption: traditional ? "四季石印" : "四季石印", carving: .yin, motif: .cloud, organic: true, fontSize: 70),
            guofengArtSquare("浪", caption: traditional ? "國風海浪章" : "国风海浪章", carving: .yin, motif: .wave, organic: true, fontSize: 108),
            guofengArtSquare("好", caption: traditional ? "國風花鳥章" : "国风花鸟章", carving: .yin, motif: .plum, organic: true, fontSize: 108),
        ],
        .triangle:[
            Demo(seal:AnySeal(TriangleSeal.init(color: .red, lineWidth: 5, textContents: [
                
                .mainTitle:.init(content: "检".localized(), font: chineseFont, fontSize: 90, fontSizeRange: .init(min: 20, max: 120, theStep: 1), offset: 35, offsetRange: .init(min: -70, max: 70, theStep: 1))
                
            ], isThirdSideUp: false, subType: .single))),
            
            Demo(seal: AnySeal(TriangleSeal.init(color: .red, lineWidth: 5, textContents: [
                
                .mainTitle:.init(content: "作废".localized(), font: chineseFont, fontSize: 60, fontSizeRange: .init(min: 20, max: 120, theStep: 1), offset: -30, offsetRange: .init(min: -70, max: 70, theStep: 1))
                
            ], isThirdSideUp: true, subType: .single))),
            
            Demo(seal: AnySeal(TriangleSeal.init(color: .red, lineWidth: 5, textContents: [
                
                .mainTitle:.init(content: "合格".localized(), font: chineseFont, fontSize: 50, fontSizeRange: .init(min: 20, max: 100, theStep: 1), offset: 35, offsetRange: .init(min: 0, max: 70, theStep: 1)),
                .subTitle:.init(content: "质检员".localized(), font: chineseFont, fontSize: 50, fontSizeRange: .init(min: 20, max: 100, theStep: 1), offset: 35, offsetRange: .init(min: 0, max: 70, theStep: 1))
                
            ], isThirdSideUp: false, subType: .twoAspectOne))),
            
            Demo(seal:AnySeal(TriangleSeal.init(color: .red, lineWidth: 5, textContents: [
                
                .mainTitle:.init(content: "合格".localized(), font: chineseFont, fontSize: 45, fontSizeRange: .init(min: 20, max: 100, theStep: 1), offset: -35, offsetRange: .init(min:-50, max: 30, theStep: 1)),
                .subTitle:.init(content: "质检员".localized(), font: chineseFont, fontSize: 35, fontSizeRange: .init(min: 20, max: 100, theStep: 1), offset: -55, offsetRange: .init(min: -60, max: 20, theStep: 1))
                
            ], isThirdSideUp: true, subType: .twoAspectOne))),
            
            Demo(seal:AnySeal(TriangleSeal.init(color: .red, lineWidth: 5, textContents: [
                
                .mainTitle:.init(content: "QC", font: .arial, fontSize: 40, fontSizeRange: .init(min: 20, max: 100, theStep: 1), offset: 35, offsetRange: .init(min: 0, max: 70, theStep: 1)),
                .subTitle:.init(content: "2020.09.10", font: .arial, fontSize: 25, fontSizeRange: .init(min: 20, max: 80, theStep: 1), offset: 25, offsetRange: .init(min: 0, max: 70, theStep: 1)),
                .detail:.init(content: "不合格".localized(), font: chineseFont, fontSize: 40, fontSizeRange: .init(min: 20, max: 100, theStep: 1), offset: 35, offsetRange: .init(min: 0, max: 70, theStep: 1))
                
            ], isThirdSideUp: false, subType: .oneOneTwoAspect))),
            
            Demo(seal:AnySeal(TriangleSeal.init(color: .red, lineWidth: 5, textContents: [
                
                .mainTitle:.init(content: "合格".localized(), font: chineseFont, fontSize: 35, fontSizeRange: .init(min: 20, max: 100, theStep: 1), offset: 20, offsetRange: .init(min: 0, max: 70, theStep: 1)),
                .subTitle:.init(content: "质检员".localized(), font: chineseFont, fontSize: 35, fontSizeRange: .init(min: 20, max: 100, theStep: 1), offset: 35, offsetRange: .init(min: 0, max: 70, theStep: 1)),
                .detail:.init(content: "01", font: .arial, fontSize: 40, fontSizeRange: .init(min: 20, max: 100, theStep: 1), offset: 10, offsetRange: .init(min: 0, max: 70, theStep: 1))
                
            ], isThirdSideUp: true, subType: .oneOneTwoAspect))),
            
            
        ],
        .ellipse:[
            Demo(seal:AnySeal(EllipseSeal.init(color: .red, lineWidth: 10, textContents: [
                
                .mainTitle: .init(content: "超级酷炫科技有限公司".localized(), font: chineseFont, fontSize: 30, fontSizeRange: .init(min: 20, max: 100, theStep: 1), offset: 28, offsetRange: .init(min: 0, max: 70, theStep: 1),wordSpace: 3),
                .subTitle: .init(content: "发票专用章".localized(), font: chineseFont, fontSize: 26, fontSizeRange: .init(min: 20, max: 60, theStep: 1), offset: 24, offsetRange: .init(min: 10, max: 100, theStep: 1)),
                .detail:.init(content: "9142XXXXXXXXXX88", font: .arial, fontSize: 18, fontSizeRange: .init(min: 10, max: 50, theStep: 1), offset: 5, offsetRange: .init(min: 0, max: 50, theStep: 1))
            ], centerImage: .init(image: .none, side: 50, offset: 0)))),
            
            Demo(seal: AnySeal(EllipseSeal.init(color: .red, lineWidth: 10, textContents: [
                
                .mainTitle: .init(content: "超级酷炫科技有限公司".localized(), font: chineseFont, fontSize: 30, fontSizeRange: .init(min: 20, max: 100, theStep: 1), offset: 28, offsetRange: .init(min: 0, max: 70, theStep: 1),wordSpace: 3),
                .subTitle: .init(content: "发票专用章".localized(), font: chineseFont, fontSize: 26, fontSizeRange: .init(min: 20, max: 60, theStep: 1), offset: 24, offsetRange: .init(min: 10, max: 100, theStep: 1)),
                .detail:.init(content: "9142XXXXXXXXXX88", font: .arial, fontSize: 18, fontSizeRange: .init(min: 10, max: 50, theStep: 1), offset: 5, offsetRange: .init(min: 0, max: 50, theStep: 1)),
                .codeString:.init(content: "1234567890102", font: .arial, fontSize: 20, fontSizeRange: .init(min: 10, max: 40, theStep: 1), offset: 12, offsetRange: .init(min: 0, max: 50, theStep: 1),wordSpace: 2)
            ], centerImage: .init(image: .none, side: 50, offset: 0)))),
            
            Demo(seal:AnySeal(EllipseSeal.init(color: .red, lineWidth: 10, textContents: [
                
                .mainTitle: .init(content: "超级酷炫科技有限公司".localized(), font: chineseFont, fontSize: 30, fontSizeRange: .init(min: 20, max: 100, theStep: 1), offset: 28, offsetRange: .init(min: 0, max: 70, theStep: 1),wordSpace: 2),
                .subTitle: .init(content: "合同专用章".localized(), font: chineseFont, fontSize: 28, fontSizeRange: .init(min: 20, max: 60, theStep: 1), offset: 25, offsetRange: .init(min: 10, max: 100, theStep: 1)),
                .codeString:.init(content: "1234567890102", font: .arial, fontSize: 20, fontSizeRange: .init(min: 10, max: 40, theStep: 1), offset: 12, offsetRange: .init(min: 0, max: 50, theStep: 1),wordSpace: 2)
            ], centerImage: .init(image: .star, side: 46, offset: 0)))),
            
            Demo(seal: AnySeal(EllipseSeal.init(color: .red, lineWidth: 10, textContents: [
                
                .mainTitle: .init(content: "超级酷炫科技有限公司".localized(), font: chineseFont, fontSize: 30, fontSizeRange: .init(min: 20, max: 100, theStep: 1), offset: 28, offsetRange: .init(min: 0, max: 70, theStep: 1),wordSpace: 2),
                .subTitle: .init(content: "合同专用章".localized(), font: chineseFont, fontSize: 28, fontSizeRange: .init(min: 20, max: 60, theStep: 1), offset: 40, offsetRange: .init(min: 10, max: 100, theStep: 1)),
            ], centerImage: .init(image: .star, side: 46, offset: 0)))),
            
            Demo(seal: AnySeal(EllipseSeal.init(color: .red, lineWidth: 10, textContents: [
                
                .mainTitle: .init(content: "超级酷炫科技有限公司".localized(), font: chineseFont, fontSize: 30, fontSizeRange: .init(min: 20, max: 100, theStep: 1), offset: 28, offsetRange: .init(min: 0, max: 70, theStep: 1),wordSpace: 2),
                .codeString:.init(content: "1234567890102", font: .arial, fontSize: 20, fontSizeRange: .init(min: 10, max: 40, theStep: 1), offset: 12, offsetRange: .init(min: 0, max: 50, theStep: 1))
            ], centerImage: .init(image: .star, side: 46, offset: 0)))),
            
            Demo(seal: AnySeal(EllipseSeal.init(color: .red, lineWidth: 10, textContents: [
                
                .mainTitle: .init(content: "超级酷炫科技有限公司".localized(), font: chineseFont, fontSize: 30, fontSizeRange: .init(min: 20, max: 100, theStep: 1), offset: 28, offsetRange: .init(min: 0, max: 70, theStep: 1),wordSpace: 2),
                
            ], centerImage: .init(image: .star, side: 46, offset: 0)))),
            Demo(seal: AnySeal(EllipseSeal(color: .navy, lineWidth: 9, textContents: [
                .mainTitle: templateText(traditional ? "晨光國際貿易有限公司" : "超级酷炫科技有限公司", chineseFont, 27, offset: 32),
                .subTitle: templateText(traditional ? "報關專用章" : "报关专用章", chineseFont, 26),
                .codeString: templateText(traditional ? "TW-CUS-24581930" : "1101960088", .arial, 17, offset: 12),
            ], centerImage: .none)), caption: traditional ? "報關專用章" : "报关专用章"),

            Demo(seal: AnySeal(EllipseSeal(color: .red, lineWidth: 8, textContents: [
                .mainTitle: .init(content: "SUPER COOL INTERNATIONAL CO., LTD.", font: .arial, fontSize: 17, fontSizeRange: .init(min: 12, max: 32, theStep: 1), offset: 0, offsetRange: .init(min: -15, max: 20, theStep: 1), wordSpace: 1),
                .detail: .init(content: traditional ? "超級酷炫國際貿易有限公司" : "超级酷炫国际贸易有限公司", font: chineseFont, fontSize: 19, fontSizeRange: .init(min: 12, max: 34, theStep: 1), offset: 0, offsetRange: .init(min: -15, max: 20, theStep: 1), wordSpace: 2),
                .subTitle: .init(content: traditional ? "合約專用章" : "合同专用章", font: chineseFont, fontSize: 20, fontSizeRange: .init(min: 12, max: 34, theStep: 1), offset: 20, offsetRange: .init(min: 0, max: 40, theStep: 1), isBold: true),
            ], centerImage: .init(image: .star, side: 34, offset: 0), bilingualRing: true)), caption: traditional ? "中英文橢圓章" : "中英文椭圆章"),

            Demo(seal: AnySeal(EllipseSeal(color: .navy, lineWidth: 8, textContents: [
                .mainTitle: .init(content: "SUPER COOL TRADING CO., LTD.", font: .arial, fontSize: 17, fontSizeRange: .init(min: 12, max: 32, theStep: 1), offset: 0, offsetRange: .init(min: -15, max: 20, theStep: 1), wordSpace: 1),
                .detail: .init(content: traditional ? "超級酷炫國際貿易有限公司" : "超级酷炫国际贸易有限公司", font: chineseFont, fontSize: 19, fontSizeRange: .init(min: 12, max: 34, theStep: 1), offset: 0, offsetRange: .init(min: -15, max: 20, theStep: 1), wordSpace: 2),
                .subTitle: .init(content: traditional ? "報關專用章" : "报关专用章", font: chineseFont, fontSize: 20, fontSizeRange: .init(min: 12, max: 34, theStep: 1), offset: 20, offsetRange: .init(min: 0, max: 40, theStep: 1), isBold: true),
                .codeString: .init(content: "CUSTOMS 1101960088", font: .arial, fontSize: 14, fontSizeRange: .init(min: 10, max: 26, theStep: 1), offset: 0, offsetRange: .init(min: -10, max: 20, theStep: 1)),
            ], centerImage: .init(image: .globe, side: 34, offset: 0), bilingualRing: true)), caption: traditional ? "中英文報關章" : "中英文报关章"),
        ],
    ] }
    
    private static func traditionalChineseSeals() -> [SealShape: [Demo]] {
        let base = chineseSeals(font: .songtiTC, traditional: true)

        // 1. 台灣公司大章（8分 24mm / 9分 27mm 篆體 / 1吋 30mm）& 負責人小章（5分 15mm / 6分 18mm）
        var twBig24Title = templateText("晨光科技股份有限公司", .songtiTC, 58)
        twBig24Title.layout = .columns
        let twBig24 = Demo(
            seal: AnySeal(SquareSeal(
                color: .red,
                lineWidth: 7,
                textContents: [.mainTitle: twBig24Title],
                frameStyle: .single,
                physicalWidthMm: 24,
                physicalHeightMm: 24
            )),
            caption: "台灣大章 24mm"
        )

        var twBig27 = sealScriptSquare("晨光科技有限公司", caption: "台灣大章 27mm", carving: .yang, frame: .single, fontSize: 64)
        if var sq = twBig27.seal.seal as? SquareSeal {
            sq.physicalWidthMm = 27
            sq.physicalHeightMm = 27
            twBig27 = Demo(seal: AnySeal(sq), caption: "台灣大章 27mm")
        }

        var twBig30Title = templateText("晨光科技股份有限公司", .songtiTC, 60)
        twBig30Title.layout = .columns
        let twBig30 = Demo(
            seal: AnySeal(SquareSeal(
                color: .red,
                lineWidth: 7,
                textContents: [.mainTitle: twBig30Title],
                frameStyle: .outerBorder,
                physicalWidthMm: 30,
                physicalHeightMm: 30
            )),
            caption: "台灣大章 30mm"
        )

        var twSmall15Title = templateText("陳明華印", .songtiTC, 78)
        twSmall15Title.layout = .columns
        let twSmall15 = Demo(
            seal: AnySeal(SquareSeal(
                color: .red,
                lineWidth: 6,
                textContents: [.mainTitle: twSmall15Title],
                physicalWidthMm: 15,
                physicalHeightMm: 15
            )),
            caption: "負責人小章 15mm"
        )

        var twSmall18Title = templateText("林志豪印", .songtiTC, 76)
        twSmall18Title.layout = .vertical
        let twSmall18 = Demo(
            seal: AnySeal(RoundSeal(
                color: .red,
                lineWidth: 7,
                textContents: [.mainTitle: twSmall18Title],
                centerImage: .none,
                verticalName: true,
                physicalWidthMm: 18,
                physicalHeightMm: 18
            )),
            caption: "負責人小章 18mm"
        )

        // 2. 台灣統一發票專用章（橢圓 40×35 mm 藍 / 紫 & 方形 40×35 mm 紅）
        let twInvoiceBlue = Demo(
            seal: AnySeal(EllipseSeal(
                color: .navy,
                lineWidth: 7,
                textContents: [
                    .mainTitle: templateText("晨光科技股份有限公司", .songtiTC, 21, offset: 22),
                    .dateString: templateText("統一編號：24581930", .arial, 18),
                    .subTitle: templateText("台北市信義區松仁路100號8樓", .songtiTC, 15, offset: 8),
                    .codeString: templateText("統一發票專用章", .songtiTC, 18, offset: 14),
                ],
                centerImage: .none,
                customAspectRatio: 40.0 / 35.0,
                physicalWidthMm: 40,
                physicalHeightMm: 35
            )),
            caption: "統一發票章(藍)"
        )

        let twInvoicePurple = Demo(
            seal: AnySeal(EllipseSeal(
                color: .purple,
                lineWidth: 7,
                textContents: [
                    .mainTitle: templateText("晨光科技股份有限公司", .songtiTC, 21, offset: 22),
                    .dateString: templateText("統一編號：24581930", .arial, 18),
                    .subTitle: templateText("台北市信義區松仁路100號8樓", .songtiTC, 15, offset: 8),
                    .codeString: templateText("統一發票專用章", .songtiTC, 18, offset: 14),
                ],
                centerImage: .none,
                customAspectRatio: 40.0 / 35.0,
                physicalWidthMm: 40,
                physicalHeightMm: 35
            )),
            caption: "統一發票章(紫)"
        )

        var twInvoiceRectText = templateText(
            "晨光科技股份有限公司\n統一編號：24581930\n台北市信義區松仁路100號8樓\n統一發票專用章",
            .songtiTC,
            24
        )
        twInvoiceRectText.layout = .horizontal
        twInvoiceRectText.isBold = true
        twInvoiceRectText.lineSpace = 6
        let twInvoiceRect = Demo(
            seal: AnySeal(RectSeal(
                color: .red,
                lineWidth: 5,
                textContents: [.mainTitle: twInvoiceRectText],
                widthAspectHeight: 40.0 / 35.0,
                physicalWidthMm: 40,
                physicalHeightMm: 35
            )),
            caption: "統一發票章(方)"
        )

        // 3. 香港簽名條形章（64×24 mm / 65×25 mm）
        var hkSignTopBlue = templateText(
            "For and on behalf of\nHARBOUR VIEW TRADING LIMITED\n海景貿易有限公司",
            .pingfangTC,
            21
        )
        hkSignTopBlue.layout = .horizontal
        hkSignTopBlue.isBold = true
        hkSignTopBlue.lineSpace = 4
        var hkSignSubBlue = templateText("Authorized Signature(s)", .arial, 20)
        hkSignSubBlue.layout = .horizontal
        let hkSignBarBlue = Demo(
            seal: AnySeal(RectSeal(
                color: .navy,
                lineWidth: 4,
                textContents: [.mainTitle: hkSignTopBlue, .subTitle: hkSignSubBlue],
                widthAspectHeight: 64.0 / 24.0,
                physicalWidthMm: 64,
                physicalHeightMm: 24,
                signatureLine: true
            )),
            caption: "香港條形章(藍)"
        )

        var hkSignTopPurple = templateText(
            "For and on behalf of\nVICTORIA PACIFIC HOLDINGS LTD.\n維港太平洋控股有限公司",
            .pingfangTC,
            21
        )
        hkSignTopPurple.layout = .horizontal
        hkSignTopPurple.isBold = true
        hkSignTopPurple.lineSpace = 4
        var hkSignSubPurple = templateText("Authorized Signature(s)", .arial, 20)
        hkSignSubPurple.layout = .horizontal
        let hkSignBarPurple = Demo(
            seal: AnySeal(RectSeal(
                color: .purple,
                lineWidth: 4,
                textContents: [.mainTitle: hkSignTopPurple, .subTitle: hkSignSubPurple],
                widthAspectHeight: 65.0 / 25.0,
                physicalWidthMm: 65,
                physicalHeightMm: 25,
                signatureLine: true
            )),
            caption: "香港條形章(紫)"
        )

        // 4. 香港小圓章 Company Chop（Ø 21–24 mm，雙外圈 + 內圈）
        let hkChopBlue = Demo(
            seal: AnySeal(RoundSeal(
                color: .navy,
                lineWidth: 6,
                textContents: [
                    .mainTitle: templateText("HARBOUR VIEW TRADING LIMITED", .arial, 20, offset: 4),
                    .subTitle: templateText("*", .arial, 36),
                    .codeString: templateText("海景貿易有限公司", .pingfangTC, 21, offset: 4),
                ],
                centerImage: .none,
                corporateInnerRing: true,
                doubleOuterRing: true,
                physicalWidthMm: 21,
                physicalHeightMm: 21
            )),
            caption: "香港小圓章(藍)"
        )

        let hkChopPurple = Demo(
            seal: AnySeal(RoundSeal(
                color: .purple,
                lineWidth: 6,
                textContents: [
                    .mainTitle: templateText("VICTORIA PACIFIC HOLDINGS LTD.", .arial, 19, offset: 4),
                    .subTitle: templateText("*", .arial, 36),
                    .codeString: templateText("維港太平洋控股有限公司", .pingfangTC, 20, offset: 4),
                ],
                centerImage: .none,
                corporateInnerRing: true,
                doubleOuterRing: true,
                physicalWidthMm: 24,
                physicalHeightMm: 24
            )),
            caption: "香港小圓章(紫)"
        )

        // 繁體無五角星商業圓章
        let nonStarContract = Demo(
            seal: AnySeal(RoundSeal(
                color: .red,
                lineWidth: 9,
                textContents: [
                    .mainTitle: templateText("晨光科技股份有限公司", .songtiTC, 32),
                    .subTitle: templateText("合約專用章", .songtiTC, 28),
                ],
                centerImage: .none,
                corporateInnerRing: true
            )),
            caption: "合約專用章"
        )

        let filteredSquares = (base[.square] ?? []).filter { demo in
            demo.seal.seal.textContents[.mainTitle]?.content != "某某某印"
        }
        let filteredRects = Array((base[.rect] ?? []).dropFirst(4))
        return [
            .square: [twBig24, twBig27, twBig30, twSmall15] + filteredSquares,
            .rect: [hkSignBarBlue, hkSignBarPurple, twInvoiceRect] + filteredRects,
            .ellipse: [twInvoiceBlue, twInvoicePurple] + (base[.ellipse]?.suffix(3).map { $0 } ?? []),
            .round: [hkChopBlue, hkChopPurple, twSmall18, nonStarContract] + (base[.round]?.suffix(14).map { $0 } ?? []),
            .triangle: base[.triangle] ?? [],
        ]
    }

    private static func sortAllDemos(from templates: [SealShape: [Demo]], language: SealLanguage) -> [Demo] {
        let items = SealShape.allCases.sorted().flatMap { templates[$0] ?? [] }
        let featured: [String]
        switch language {
        case .korean:
            featured = ["김민수", "정하늘", "이수진", "주식회사새봄", "한빛재단직인", "승인", "확인", "접수", "처리완료"]
        case .japanese:
            featured = ["佐藤", "日付印", "和暦日付印（令和）", "承認済", "確認済", "処理済", "領収済", "検収済", "至急", "社外秘"]
        case .traditional:
            featured = ["台灣大章 24mm", "負責人小章 15mm", "統一發票章(藍)", "香港條形章(藍)", "香港小圓章(藍)", "台灣大章 27mm", "統一發票章(方)", "香港條形章(紫)", "香港小圓章(紫)"]
        case .german:
            featured = ["Kontierungsstempel 60×40", "Eingangsstempel 49×28", "Rechnungsprüfung 74×48", "Firmenstempel DE 58×22", "Firmenstempel AT 47×18", "Firmenstempel CH 57×21", "Praxisstempel 58×22", "Rundstempel GmbH"]
        case .french:
            if Locale.current.region?.identifier == "CA" {
                featured = ["Québec Inc. 58×22", "Bon pour accord", "Reçu le + Date", "Payé le + Date", "Comptabilisé 60×40", "Cachet Rond SAS", "Cachet SAS 58×22", "Cachet APE 2025 60×33"]
            } else {
                featured = ["Cachet SAS 58×22", "Cachet APE 2025 60×33", "Belgique BCE 0XXX", "Belgique BCE 1XXX", "Bon pour accord", "Reçu le + Date", "Payé le + Date", "Comptabilisé 60×40"]
            }
        case .english:
            featured = ["AEC Review 3×2\"", "AP Coding 2.5×1.5\"", "Approved + Date", "Paid + Date", "Received + Date", "Received + Sign", "Address Block 2.5×1\"", "Corporate Seal", "UK Company Seal", "AU Common Seal"]
        case .arabic:
            featured = ["ختم شركة ثنائي (السعودية)", "ختم شركة ثنائي (الإمارات)", "ختم بيضاوي ثنائي (50×30)", "ختم شركة (السعودية 50×28)", "معتمد / APPROVED", "مدفوع / PAID", "مستلم / RECEIVED", "نسخة طبق الأصل / TRUE COPY", "معتمد (ميلادي + هجري)", "ختم التوقيع المعتمد"]
        default: return items
        }
        func rank(_ demo: Demo) -> Int {
            if let caption = demo.caption, let idx = featured.firstIndex(of: caption) {
                return idx
            }
            let fields = demo.seal.seal.textContents
            let label = fields[.dateString] == nil ? fields[.mainTitle]?.content : "日付印"
            return label.flatMap { featured.firstIndex(of: $0) } ?? featured.count
        }
        return items.sorted { rank($0) < rank($1) }
    }
}
