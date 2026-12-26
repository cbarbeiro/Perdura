import Foundation
import Testing
import UserNotifications

@testable import Perdura

struct ReminderTests {
    private let lisbon = TimeZone(identifier: "Europe/Lisbon")!

    private func purchase(endingOn day: String, name: String = "Kettle") -> Purchase {
        var purchase = TestSupport.purchase(name)
        purchase.warranty = .until(TestSupport.day(day))
        return purchase
    }

    private func moment(_ day: String, hour: Int) -> Date {
        TestSupport.day(day).date(in: lisbon, hour: hour)
    }

    @Test
    func comeThirtyAndSevenDaysBefore() {
        let reminders = ReminderPlan.reminders(
            for: [purchase(endingOn: "2026-12-31")], after: moment("2026-06-01", hour: 12), in: lisbon
        )
        #expect(reminders.map(\.day) == [TestSupport.day("2026-12-01"), TestSupport.day("2026-12-24")])
        #expect(reminders.map(\.daysLeft) == [30, 7])
    }

    @Test
    func leaveOutWhatHasPassed() {
        let purchases = [purchase(endingOn: "2026-12-31"), purchase(endingOn: "2020-01-01")]
        let before = ReminderPlan.reminders(for: purchases, after: moment("2026-12-24", hour: 9), in: lisbon)
        let after = ReminderPlan.reminders(for: purchases, after: moment("2026-12-24", hour: 10), in: lisbon)
        #expect(before.map(\.daysLeft) == [7])
        #expect(after.isEmpty)
    }

    @Test
    func skipPurchasesWithoutAWarranty() {
        var gift = TestSupport.purchase()
        gift.warranty = .noWarranty
        #expect(ReminderPlan.reminders(for: [gift], after: .distantPast, in: lisbon).isEmpty)
    }

    @Test
    func keepTheSoonestWithinTheLimit() {
        let purchases = (0..<50).map { number in
            var purchase = TestSupport.purchase()
            purchase.warranty = .until(TestSupport.day("2027-01-31").adding(days: number * 40))
            return purchase
        }
        let reminders = ReminderPlan.reminders(for: purchases, after: moment("2026-06-01", hour: 12), in: lisbon)
        #expect(reminders.count == ReminderPlan.limit)
        #expect(reminders.first?.day == TestSupport.day("2027-01-01"))
        #expect(reminders.map(\.day) == reminders.map(\.day).sorted())
        #expect(Set(reminders.map(\.id)).count == reminders.count)
    }

    @Test
    func neverSayWhatWasBought() throws {
        let secret = purchase(endingOn: "2027-12-31", name: "Surprise present")
        let reminder = try #require(ReminderPlan.reminders(for: [secret], after: .now).first)
        let request = ReminderScheduler.request(for: reminder)
        #expect(!request.content.title.contains("Surprise"))
        #expect(!request.content.body.contains("Surprise"))
        #expect(request.content.userInfo.isEmpty)
        #expect(request.content.body.contains("30"))

        let trigger = try #require(request.trigger as? UNCalendarNotificationTrigger)
        #expect(trigger.dateComponents.hour == ReminderPlan.hour)
        #expect(trigger.dateComponents.day == reminder.day.day)
        #expect(trigger.nextTriggerDate() != nil)
    }
}
