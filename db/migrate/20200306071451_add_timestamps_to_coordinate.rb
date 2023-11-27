class AddTimestampsToCoordinate < ActiveRecord::Migration
  def up
    change_table :coordinates do |t|
      t.timestamps
    end
  end

  def down
    remove_column :coordinates, :created_at
    remove_column :coordinates, :updated_at
  end
end
