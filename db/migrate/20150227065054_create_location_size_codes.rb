class CreateLocationSizeCodes < ActiveRecord::Migration
  def change
    create_table :location_size_codes do |t|
      t.integer      :facility_id
      t.string       :name, limit: 24
      t.string       :description, limit: 100
      t.decimal      :length, precision: 12, scale: 3
      t.decimal      :width, precision: 12, scale: 3
      t.decimal      :height, precision: 12, scale: 3
	    t.string       :dimension_uom, limit: 10
      t.decimal      :max_weight, precision: 12, scale: 3
	    t.string       :weight_uom, limit: 10
      t.integer      :creator_id
      t.integer      :updater_id
      t.timestamps
    end
    add_index :location_size_codes, [:facility_id, :name], unique: true
  end
end
