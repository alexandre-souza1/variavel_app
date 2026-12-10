module ChecklistTracking
  class PersonalSummary
    attr_reader :employee, :year, :total

    def initialize(employee:, year: Date.current.year)
      @employee = employee
      @year = year.to_i
      @available = eligible_employee?
      @total = report.total if @available
    end

    def available?
      @available
    end

    def to_h
      return { available: false } unless available?

      { available: true, year: year, total: total,
        counting_rule: 'Faltas confirmadas e não desconsideradas; colaborador, data e tipo contam uma vez.' }
    end

    private

    def eligible_employee?
      employee.present? && ChecklistTracking::Eligibility.new(employee: employee, date: Date.current).allowed_kinds.present?
    end

    def report
      scope = ChecklistOccurrence.from_tracking_sources.active
        .where(employee_id: employee.id, occurred_on: Date.new(year, 1, 1)..Date.new(year, 12, 31))
      ChecklistTracking::Report.new(scope: scope, year: year)
    end
  end
end
