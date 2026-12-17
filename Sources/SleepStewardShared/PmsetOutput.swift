/// Reads `pmset -g`: one setting per line, its name then its value, separated by spaces or tabs.
/// The value can be followed by a note (`sleep 1 (sleep prevented by sharingd)`).
public enum PmsetOutput {
    /// The integer after `name` on the first line that starts with exactly that name.
    public static func integer(_ name: String, in output: String) -> Int? {
        for line in output.split(separator: "\n") {
            let fields = line.split(whereSeparator: { $0 == " " || $0 == "\t" })
            if fields.count >= 2, fields[0] == name { return Int(fields[1]) }
        }
        return nil
    }
}
