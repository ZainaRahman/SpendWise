
import Foundation

extension Date {


    var startOfMonth: Date {
        let calendar = Calendar.current
        let parts = calendar.dateComponents([.year, .month], from: self)
        return calendar.date(from: parts) ?? self
    }


    func isInSameMonth(as other: Date) -> Bool {
        Calendar.current.isDate(self, equalTo: other, toGranularity: .month)
    }


    var numberOfDaysInMonth: Int {
        Calendar.current.range(of: .day, in: .month, for: self)?.count ?? 30
    }


    var dayOfMonth: Int {
        Calendar.current.component(.day, from: self)
    }


    var daysLeftInMonth: Int {
        numberOfDaysInMonth - dayOfMonth + 1
    }
}
