class CreateLaneAddnlAttrs < ActiveRecord::Migration
  def self.up
    create_table :lane_addnl_attrs do |t|
      t.integer  :lane_id
      t.string   :location_type, :limit => 12 #origin/destination
      t.boolean  :include,       :default => true #true for include, false for exclude
      t.string   :pin,           :limit => 8
      t.string   :city,          :limit => 50
      t.string   :state,         :limit => 35
      t.timestamps
    end
  end

  def self.down
    drop_table :lane_addnl_attrs
  end
end
