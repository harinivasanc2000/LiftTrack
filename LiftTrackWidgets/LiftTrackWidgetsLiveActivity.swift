//
//  LiftTrackWidgetsLiveActivity.swift
//  LiftTrackWidgets
//
//  Created by Hari Nivasan Chandrasekaran on 02/05/2026.
//

import ActivityKit
import WidgetKit
import SwiftUI

struct LiftTrackWidgetsAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        // Dynamic stateful properties about your activity go here!
        var emoji: String
    }

    // Fixed non-changing properties about your activity go here!
    var name: String
}

struct LiftTrackWidgetsLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: LiftTrackWidgetsAttributes.self) { context in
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

extension LiftTrackWidgetsAttributes {
    fileprivate static var preview: LiftTrackWidgetsAttributes {
        LiftTrackWidgetsAttributes(name: "World")
    }
}

extension LiftTrackWidgetsAttributes.ContentState {
    fileprivate static var smiley: LiftTrackWidgetsAttributes.ContentState {
        LiftTrackWidgetsAttributes.ContentState(emoji: "😀")
     }
     
     fileprivate static var starEyes: LiftTrackWidgetsAttributes.ContentState {
         LiftTrackWidgetsAttributes.ContentState(emoji: "🤩")
     }
}

#Preview("Notification", as: .content, using: LiftTrackWidgetsAttributes.preview) {
   LiftTrackWidgetsLiveActivity()
} contentStates: {
    LiftTrackWidgetsAttributes.ContentState.smiley
    LiftTrackWidgetsAttributes.ContentState.starEyes
}
