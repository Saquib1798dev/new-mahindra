class CreateStaticRoutes < ActiveRecord::Migration
  def self.up
    create_table :static_routes do |t|
      t.string      :name, :string => 100
      t.integer     :lane_id
      t.userstamps
      t.timestamps
    end
  end

  def self.down
    drop_table :static_routes
  end
end
