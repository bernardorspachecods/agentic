import Foundation
import AgenticCore

/// `PromptImages` (the image references of task text) and the title rule that ignores them.
func promptImagesChecks() -> [Outcome] {
    let root = URL(fileURLWithPath: "/work/repo")
    var outcomes = [Outcome]()
    outcomes.append(expectEqual("images absolutize: a relative destination is joined to the root",
                                PromptImages.absolutized("See ![](.notes-assets/a.png).", root: root),
                                "See ![](/work/repo/.notes-assets/a.png)."))
    outcomes.append(expectEqual("images absolutize: ./ is standardized away",
                                PromptImages.absolutized("![x](./x.png)", root: root), "![x](/work/repo/x.png)"))
    outcomes.append(expectEqual("images absolutize: .. is resolved",
                                PromptImages.absolutized("![x](a/../b/x.png)", root: root), "![x](/work/repo/b/x.png)"))
    outcomes.append(expectEqual("images absolutize: an absolute path is kept",
                                PromptImages.absolutized("![x](/tmp/x.png)", root: root), "![x](/tmp/x.png)"))
    outcomes.append(expectEqual("images absolutize: an http URL is kept",
                                PromptImages.absolutized("![x](https://e.com/x.png)", root: root), "![x](https://e.com/x.png)"))
    outcomes.append(expectEqual("images absolutize: a file URL is kept",
                                PromptImages.absolutized("![x](file:///tmp/x.png)", root: root), "![x](file:///tmp/x.png)"))
    outcomes.append(expectEqual("images absolutize: a titled reference is kept",
                                PromptImages.absolutized("![a](x.png \"t\")", root: root), "![a](x.png \"t\")"))
    outcomes.append(expectEqual("images absolutize: an angle-bracket destination is kept",
                                PromptImages.absolutized("![a](<x.png>)", root: root), "![a](<x.png>)"))
    outcomes.append(expectEqual("images absolutize: two references on a line are both rewritten",
                                PromptImages.absolutized("![a](x.png) and ![b](y.png)", root: root),
                                "![a](/work/repo/x.png) and ![b](/work/repo/y.png)"))
    outcomes.append(expectEqual("images absolutize: text with no image is unchanged",
                                PromptImages.absolutized("plain (text) [link](x.png)", root: root),
                                "plain (text) [link](x.png)"))
    outcomes.append(expectEqual("images paths: order of first appearance, duplicates removed",
                                PromptImages.paths(in: "![](b.png) ![](a.png) ![](b.png)", root: root),
                                ["/work/repo/b.png", "/work/repo/a.png"]))
    outcomes.append(expectEqual("images paths: an http image is skipped",
                                PromptImages.paths(in: "![](https://e.com/x.png) ![](c.png)", root: root),
                                ["/work/repo/c.png"]))
    outcomes.append(expectEqual("images paths: a file URL becomes its path",
                                PromptImages.paths(in: "![](file:///tmp/d.png)", root: root), ["/tmp/d.png"]))
    outcomes.append(expectEqual("images paths: an absolute path is kept",
                                PromptImages.paths(in: "![](/tmp/e.png)", root: root), ["/tmp/e.png"]))
    outcomes.append(expectEqual("images paths: text with no image gives none",
                                PromptImages.paths(in: "no images here", root: root), []))
    outcomes.append(expectEqual("images remove: references are removed, text kept",
                                PromptImages.removingReferences(from: "Fix the header ![](.notes-assets/a.png)"),
                                "Fix the header "))
    outcomes.append(expectEqual("title: an image-only first line gives the next line's title",
                                TaskTitle.fromSelection("![](.notes-assets/a.png)\nFix login") ?? "nil", "Fix login"))
    outcomes.append(expectEqual("title: an inline image is removed from the title",
                                TaskTitle.fromSelection("Fix the header ![](.notes-assets/a.png)") ?? "nil",
                                "Fix the header"))
    outcomes.append(expectEqual("title: an image in a heading is removed",
                                TaskTitle.fromSelection("## Plan ![](a.png) now") ?? "nil", "Plan now"))
    outcomes.append(expectEqual("title: a line with only an image gives no title",
                                TaskTitle.fromSelection("![](a.png)") ?? "nil", "nil"))
    outcomes.append(expectEqual("selection draft: the body's images are absolute and the title ignores them",
                                SelectionDraft.make(selection: "Fix login ![](x.png)", root: root).map { "\($0.title)|\($0.body)" } ?? "nil",
                                "Fix login|Fix login ![](/work/repo/x.png)"))
    outcomes.append(expectEqual("selection draft: an images-only selection has no draft",
                                SelectionDraft.make(selection: "![](x.png)", root: root).map { "\($0.title)" } ?? "nil", "nil"))
    return outcomes
}
