class CreatePerformanceRatings < ActiveRecord::Migration
  def self.up
    create_table  :performance_ratings do |t|
      t.integer   :company_relationship_id
      t.string    :parameter, :limit => 50
      t.integer   :requested_count
      t.integer   :fulfilled_count
      t.datetime  :start_date
      t.datetime  :end_date
      t.userstamps
      t.timestamps
    end
  end

  def self.down
    drop_table :performance_ratings
  end
end
