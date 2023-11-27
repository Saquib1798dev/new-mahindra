class CreatePeriods < ActiveRecord::Migration
  def self.up
    create_table :periods do |t|
      t.string :name
      t.date :start_date
      t.date :end_date
      t.integer :provided_service_option_id
      t.timestamps
    end
  end

  def self.down
    drop_table :periods
  end
end
