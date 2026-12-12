import Foundation

@main
struct Activity {
    static func main() {
        while let _ = readLine() {
            let start = DispatchTime.now().uptimeNanoseconds
            let state = OutputActivity.snapshot()
            let elapsed = DispatchTime.now().uptimeNanoseconds - start
            print("\(state) \(elapsed)")
            fflush(stdout)
        }
    }
}
