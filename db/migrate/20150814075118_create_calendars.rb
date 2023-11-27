class CreateCalendars < ActiveRecord::Migration
  def change
    create_table :calendars do |t|
      t.boolean "monday_is_working", default: true
      t.string "monday_opens_at", default: "09:00", limit: 5
      t.string "monday_closes_at", default: "18:00", limit: 5

      t.boolean "tuesday_is_working", default: true
      t.string "tuesday_opens_at", default: "09:00", limit: 5
      t.string "tuesday_closes_at", default: "18:00", limit: 5

      t.boolean "wednesday_is_working", default: true
      t.string "wednesday_opens_at", default: "09:00", limit: 5
      t.string "wednesday_closes_at", default: "18:00", limit: 5

      t.boolean "thursday_is_working", default: true
      t.string "thursday_opens_at", default: "09:00", limit: 5
      t.string "thursday_closes_at", default: "18:00", limit: 5

      t.boolean "friday_is_working", default: true
      t.string "friday_opens_at", default: "09:00", limit: 5
      t.string "friday_closes_at", default: "18:00", limit: 5

      t.boolean "saturday_is_working", default: false
      t.string "saturday_opens_at", default: "", limit: 5
      t.string "saturday_closes_at", default: "", limit: 5

      t.boolean "sunday_is_working", default: false
      t.string "sunday_opens_at", default: "", limit: 5
      t.string "sunday_closes_at", default: "", limit: 5

      t.integer "calendarable_id"
      t.string "calendarable_type"

      t.timestamps
    end
  end
end
