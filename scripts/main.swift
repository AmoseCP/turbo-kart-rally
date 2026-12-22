import Cocoa
import WebKit

final class Game: NSObject, NSApplicationDelegate {
    let window = NSWindow(contentRect: NSMakeRect(0, 0, 1200, 750),
                          styleMask: [.titled, .closable, .miniaturizable, .resizable],
                          backing: .buffered, defer: false)

    func applicationDidFinishLaunching(_ notification: Notification) {
        let title = "Turbo Kart Rally"
        let menu = NSMenu()
        let appMenu = NSMenu()
        let item = NSMenuItem()
        menu.addItem(item)
        item.submenu = appMenu
        appMenu.addItem(withTitle: "Quit " + title, action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        NSApp.mainMenu = menu
        let config = WKWebViewConfiguration()
        config.mediaTypesRequiringUserActionForPlayback = []
        let view = WKWebView(frame: .zero, configuration: config)
        window.title = title
        window.isReleasedWhenClosed = false
        window.contentMinSize = NSSize(width: 800, height: 500)
        window.contentView = view
        window.center()
        window.makeKeyAndOrderFront(nil)
        window.makeFirstResponder(view)
        NSApp.activate(ignoringOtherApps: true)
        let file = Bundle.main.url(forResource: "index", withExtension: "html")!
        view.loadFileURL(file, allowingReadAccessTo: file)
        if CommandLine.arguments.contains("--smoke-test") {
            DispatchQueue.main.asyncAfter(deadline: .now() + 8) {
                view.callAsyncJavaScript("""
                    const game = window.__game;
                    if (game.state !== 'title' || Object.keys(game.mods).length !== 8) return false;
                    game.startRace();
                    const wait = () => new Promise(resolve => setTimeout(resolve, 100));
                    while (game.state === 'loading') await wait();
                    game.skipIntro();
                    while (game.state === 'countdown') await wait();
                    return game.state === 'racing' && game.world.karts.length === 8 && !game.errors().length;
                    """, arguments: [:], in: nil, in: .page) { result in
                    print(result)
                    exit((try? result.get() as? Bool) == true ? 0 : 1)
                }
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 30) { exit(2) }
        }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}

let game = Game()
let app = NSApplication.shared
app.setActivationPolicy(.regular)
app.delegate = game
app.run()
