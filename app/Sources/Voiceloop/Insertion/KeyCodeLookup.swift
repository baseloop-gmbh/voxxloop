import Carbon.HIToolbox

/// Finds the key that produces a character in the current keyboard layout, so that
/// Cmd+V is Cmd+V on QWERTY, QWERTZ, AZERTY and Dvorak alike.
enum KeyCodeLookup {
    /// The key code that types `character` while Command is held, or `nil` if the
    /// layout has none.
    static func keyCode(for character: Character) -> CGKeyCode? {
        guard let layoutData = currentLayoutData() else { return nil }
        let target = String(character)

        return layoutData.withUnsafeBytes { buffer -> CGKeyCode? in
            guard let layout = buffer.baseAddress?.assumingMemoryBound(to: UCKeyboardLayout.self) else { return nil }
            // Layouts like "Dvorak - QWERTY ⌘" switch to QWERTY while Command is held,
            // and apps match shortcuts against that.
            let commandState = UInt32((cmdKey >> 8) & 0xFF)
            for keyCode in 0..<CGKeyCode(128) {
                if translate(keyCode, modifiers: commandState, layout: layout) == target {
                    return keyCode
                }
            }
            return nil
        }
    }

    private static func currentLayoutData() -> Data? {
        // Input methods such as Japanese have no layout data of their own; their ASCII
        // layout is the one shortcuts use.
        for source in [
            TISCopyCurrentKeyboardLayoutInputSource(), TISCopyCurrentASCIICapableKeyboardLayoutInputSource(),
        ] {
            guard let source = source?.takeRetainedValue(),
                let pointer = TISGetInputSourceProperty(source, kTISPropertyUnicodeKeyLayoutData)
            else { continue }
            let data = Unmanaged<CFData>.fromOpaque(pointer).takeUnretainedValue()
            return data as Data
        }
        return nil
    }

    private static func translate(
        _ keyCode: CGKeyCode, modifiers: UInt32, layout: UnsafePointer<UCKeyboardLayout>
    ) -> String? {
        var deadKeyState: UInt32 = 0
        var length = 0
        var characters = [UniChar](repeating: 0, count: 4)
        let status = UCKeyTranslate(
            layout,
            keyCode,
            UInt16(kUCKeyActionDown),
            modifiers,
            UInt32(LMGetKbdType()),
            OptionBits(kUCKeyTranslateNoDeadKeysBit),
            &deadKeyState,
            characters.count,
            &length,
            &characters
        )
        guard status == noErr, length > 0 else { return nil }
        return String(utf16CodeUnits: characters, count: length)
    }
}
