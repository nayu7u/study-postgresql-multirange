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

    available_ranges = Reservation.reservable_range((Time.parse("2025-01-01 00:00:00"))..(Time.parse("2025-01-07 10:00:00")))

    assert_includes(available_ranges, Time.parse("2025-01-01 10:00:00")...Time.parse("2025-01-02 00:00:00"))
    assert_includes(available_ranges, Time.parse("2025-01-02 10:00:00")...Time.parse("2025-01-03 00:00:00"))
    assert_includes(available_ranges, Time.parse("2025-01-03 10:00:00")...Time.parse("2025-01-07 10:00:00"))
  end
end
