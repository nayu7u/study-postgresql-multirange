require "test_helper"

class ReservationTest < ActiveSupport::TestCase
  test "valid reservation with proper tstzrange" do
    skip
    # build a tstzrange using Postgres range literal
    r = Reservation.new
    r.time_range = "[2025-10-11 10:00:00+00,2025-10-11 11:00:00+00]"
    assert r.valid?
  end

  test "invalid when start >= end" do
    skip
    r = Reservation.new
    r.time_range = "[2025-10-11 10:00:00+00,2025-10-11 10:00:00+00]"
    assert_not r.valid?
    assert_includes r.errors[:time_range], "start must be before end"
  end

  test "multi range query by ActiveRecord::Base.connection.execute" do
    Reservation.new(time_range: Time.parse("2025-01-01 00:00:00")...Time.parse("2025-01-01 10:00:00")).save!
    Reservation.new(time_range: Time.parse("2025-01-02 00:00:00")...Time.parse("2025-01-02 10:00:00")).save!
    Reservation.new(time_range: Time.parse("2025-01-03 00:00:00")...Time.parse("2025-01-03 10:00:00")).save!

    # reservations = Reservation.all.select(:time_range)
    target_range = "tstzmultirange('{[2025-01-01 00:00:00.000000,2025-01-07 10:00:00.000000)}')"
    result = ActiveRecord::Base.connection.execute(
      <<~SQL
        with r as (
          select time_range from reservations
        )
        select unnest(#{target_range} - range_agg(r.time_range)) AS available_ranges
        from r;
      SQL
    )

    type = ActiveRecord::ConnectionAdapters::PostgreSQL::OID::Range.new(ActiveRecord::Type::DateTime.new)
    pp result.to_a
    # => [{"available_ranges" => "[\"2025-01-01 10:00:00+00\",\"2025-01-02 00:00:00+00\")"},
    #     {"available_ranges" => "[\"2025-01-02 10:00:00+00\",\"2025-01-03 00:00:00+00\")"},
    #     {"available_ranges" => "[\"2025-01-03 10:00:00+00\",\"2025-01-07 10:00:00+00\")"}]
    available_ranges = result.to_a.map(&:values).flatten.map { type.deserialize(it) }

    assert_includes(available_ranges, Time.parse("2025-01-01 10:00:00")...Time.parse("2025-01-02 00:00:00"))
    assert_includes(available_ranges, Time.parse("2025-01-02 10:00:00")...Time.parse("2025-01-03 00:00:00"))
    assert_includes(available_ranges, Time.parse("2025-01-03 10:00:00")...Time.parse("2025-01-07 10:00:00"))
  end
end
