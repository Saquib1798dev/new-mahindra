class CreateTargetsTable < ActiveRecord::Migration
  def self.up
    create_table :targets do |t|
      t.integer  :entity_id,     :null => false
      t.string   :entity_type,   :null => false, :limit => 64
      t.integer  :year,          :null => false
      t.integer  :month
      t.float    :tonnage
      t.float    :revenue
      t.timestamps
    end
  end

  def self.down
    drop_table :targets
  end
end
