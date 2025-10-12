class Reservation < ApplicationRecord
  # PostgreSQL range column :time_range (tstzrange)

  validate :time_range_present_and_valid

  # Helper accessors for start and end of the range
  def starts_at
    time_range&.begin
  end

  def ends_at
    time_range&.end
  end

  private

  def time_range_present_and_valid
    if time_range.blank?
      errors.add(:time_range, "can't be blank")
      return
    end

    # time_range.begin and .end come from PostgresRange (ActiveRecord::ConnectionAdapters::PostgreSQL::OID::Range)
    if starts_at.nil? || ends_at.nil?
      errors.add(:time_range, "must have a start and end")
      return
    end

    if starts_at >= ends_at
      errors.add(:time_range, "start must be before end")
    end
  end
end
