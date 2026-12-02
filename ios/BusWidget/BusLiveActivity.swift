import ActivityKit
import SwiftUI
import WidgetKit

/// The arrival-alert Live Activity: Lock Screen and Dynamic Island. The
/// countdown ticks on the device (Text(timerInterval:)), so it moves
/// without network updates; it goes stale 3 min after the last fetch.
@available(iOS 16.2, *)
struct BusLiveActivity: Widget {
  private static let defaults = UserDefaults(suiteName: SharedStore.appGroupId)

  var body: some WidgetConfiguration {
    ActivityConfiguration(for: LiveActivitiesAppAttributes.self) { context in
      let model = context.attributes.model(from: Self.defaults)
      LockScreenView(model: model, isStale: context.isStale)
        .padding()
        .activityBackgroundTint(Color(.systemBackground))
        .widgetURL(model.deepLink)
    } dynamicIsland: { context in
      let model = context.attributes.model(from: Self.defaults)
      return DynamicIsland {
        DynamicIslandExpandedRegion(.leading) {
          ServiceBadge(serviceNo: model.serviceNo)
        }
        DynamicIslandExpandedRegion(.trailing) {
          CountdownText(model: model, isStale: context.isStale)
            .font(.title3.monospacedDigit().weight(.semibold))
        }
        DynamicIslandExpandedRegion(.bottom) {
          VStack(alignment: .leading, spacing: 2) {
            Text(model.title).font(.subheadline).lineLimit(1)
            Text(model.detail(isStale: context.isStale)).font(.caption).foregroundStyle(.secondary)
          }
          .frame(maxWidth: .infinity, alignment: .leading)
        }
      } compactLeading: {
        Text(model.serviceNo).font(.caption.weight(.bold))
      } compactTrailing: {
        CountdownText(model: model, isStale: context.isStale)
          .font(.caption.monospacedDigit())
          .frame(maxWidth: 44)
      } minimal: {
        Text(model.serviceNo).font(.caption2.weight(.bold))
      }
      .widgetURL(model.deepLink)
    }
  }
}

@available(iOS 16.2, *)
private struct LockScreenView: View {
  let model: BusActivityModel
  let isStale: Bool

  var body: some View {
    HStack(spacing: 12) {
      ServiceBadge(serviceNo: model.serviceNo)
      VStack(alignment: .leading, spacing: 2) {
        Text(model.title).font(.subheadline).lineLimit(1)
        Text(model.detail(isStale: isStale))
          .font(.caption)
          .foregroundStyle(isStale ? Color.orange : Color.secondary)
      }
      Spacer(minLength: 4)
      CountdownText(model: model, isStale: isStale)
        .font(.title2.monospacedDigit().weight(.semibold))
        .foregroundStyle(isStale ? Color.gray : Color.primary)
    }
  }
}

private struct ServiceBadge: View {
  let serviceNo: String

  var body: some View {
    Text(serviceNo)
      .font(.headline.weight(.bold))
      .minimumScaleFactor(0.6)
      .lineLimit(1)
      .foregroundStyle(.white)
      .frame(width: 52, height: 36)
      .background(RoundedRectangle(cornerRadius: 8).fill(Color.blue))
  }
}

private struct CountdownText: View {
  let model: BusActivityModel
  let isStale: Bool

  var body: some View {
    let now = Date()
    if let range = model.countdown(now: now) {
      Text(timerInterval: range, countsDown: true)
        .multilineTextAlignment(.trailing)
    } else {
      Text(model.fallback(now: now))
    }
  }
}
