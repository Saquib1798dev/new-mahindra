class CreateCalendarExceptions < ActiveRecord::Migration
  def change
    create_table :calendar_exceptions do |t|
      t.string "exception_type", limit: 10
      t.string "effective_on"
      t.string "reason"
      t.integer "calendar_id"

      t.timestamps
    end
  end
end
