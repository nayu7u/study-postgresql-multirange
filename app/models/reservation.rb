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

  def self.reservable_range(range)
    begin_str = range.first.to_s
    end_str = range.last.to_s
    tstzmultirange = "tstzmultirange('{[#{begin_str},#{end_str})}')"

    result = ActiveRecord::Base.connection.execute(
      <<~SQL
        with r as (
          select time_range from reservations
        )
        select unnest(#{tstzmultirange} - range_agg(r.time_range)) AS available_ranges
        from r;
      SQL
    )

    type = ActiveRecord::ConnectionAdapters::PostgreSQL::OID::Range.new(ActiveRecord::Type::DateTime.new)

    result.to_a.map(&:values).flatten.map { type.deserialize(it) }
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
