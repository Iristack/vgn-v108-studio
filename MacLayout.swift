#if SWIFT_PACKAGE
import V108Device
#endif
import Foundation

extension Snapshot {
    // Offline defaults and per-key validation. Never read a user's backup here.
    static func macLayout() throws -> Snapshot {
        var image = Data(repeating: 0, count: Frame.image)
        for page in 0...Frame.layers {
            let start = page * Frame.size
            image.replaceSubrange(start..<(start + Frame.header), with: Frame.headerBytes(page))
        }
        image[Int(VMacFlagOffset)] = 1
        var map = try Snapshot(image)
        for cap in allCaps {
            map[Key(page: 0, slot: cap.id)] = cap.code
        }
        // Win acts as Option. The two Alt keys act as left and right Command.
        map[Key(page: 0, slot: 11)] = 0x00040000
        map[Key(page: 0, slot: 17)] = 0x00080000
        map[Key(page: 0, slot: 53)] = 0x00800000

        let mediaRow: [Code] = [
            0x02000070, 0x0200006f, 0x0200029f, 0x020002a0,
            0x02000221, 0x000a0022, 0x020000b6, 0x020000cd,
            0x020000b5, 0x020000e2, 0x020000ea, 0x020000e9
        ]
        for (index, action) in mediaRow.enumerated() {
            let slot = 12 + 6 * index
            map[Key(page: 0, slot: slot)] = action
            map[Key(page: 1, slot: slot)] = Code(0x3a + index)
        }
        let fnActions: [Int: Code] = [
            0: 0x08ff0000, 8: 0x07000008, 14: 0x07000005, 20: 0x07000006,
            26: 0x07000007, 59: fn, 81: 0x07000030, 86: 0x08020000,
            89: 0x08040200, 91: 0x08000002, 92: 0x08020002, 94: 0x08030100,
            95: 0x08030200, 101: 0x08040100, 120: 0x08000000
        ]
        for (slot, action) in fnActions {
            map[Key(page: 1, slot: slot)] = action
        }
        try require(map.digest == "3ba7e1f715f4523d0760aaac63f12d089ae9e9bdb9880435517128d374cda213",
                    "Mac 参考键位校验失败，请检查源码并重新构建。")
        return map
    }
}
