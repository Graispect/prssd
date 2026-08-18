//
//  prssdWidgetLiveActivity.swift
//  prssdWidget
//
//  Created by M K on 14/08/2026.
//

import ActivityKit
import WidgetKit
import SwiftUI

struct prssdWidgetAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        // Dynamic stateful properties about your activity go here!
        var emoji: String
    }

    // Fixed non-changing properties about your activity go here!
    var name: String
}

struct prssdWidgetLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: prssdWidgetAttributes.self) { context in
            // Lock screen/banner UI goes here
            VStack {
                Text("Hello \(context.state.emoji)")
            }
            .activityBackgroundTint(Color.cyan)
            .activitySystemActionForegroundColor(Color.black)

        } dynamicIsland: { context in
            DynamicIsland {
                // Expanded UI goes here.  Compose the expanded UI through
                // various regions, like leading/trailing/center/bottom
                DynamicIslandExpandedRegion(.leading) {
                    Text("Leading")
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text("Trailing")
                }
                DynamicIslandExpandedRegion(.bottom) {
                    Text("Bottom \(context.state.emoji)")
                    // more content
                }
            } compactLeading: {
                Text("L")
            } compactTrailing: {
                Text("T \(context.state.emoji)")
            } minimal: {
                Text(context.state.emoji)
            }
            .widgetURL(URL(string: "http://www.apple.com"))
            .keylineTint(Color.red)
        }
    }
}

extension prssdWidgetAttributes {
    fileprivate static var preview: prssdWidgetAttributes {
        prssdWidgetAttributes(name: "World")
    }
}

extension prssdWidgetAttributes.ContentState {
    fileprivate static var smiley: prssdWidgetAttributes.ContentState {
        prssdWidgetAttributes.ContentState(emoji: "😀")
     }
     
     fileprivate static var starEyes: prssdWidgetAttributes.ContentState {
         prssdWidgetAttributes.ContentState(emoji: "🤩")
     }
}

#Preview("Notification", as: .content, using: prssdWidgetAttributes.preview) {
   prssdWidgetLiveActivity()
} contentStates: {
    prssdWidgetAttributes.ContentState.smiley
    prssdWidgetAttributes.ContentState.starEyes
}
