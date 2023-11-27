class AddExcursionsToProducts < ActiveRecord::Migration
  def change
    create_table :allowable_excursions do |t|
      t.integer :shipper_id
      t.string  :code, limit: 64
      t.string  :description, limit: 256
      t.float   :min_temperature
      t.float   :max_temperature
      t.userstamps
      t.timestamps
    end

    add_column :products, :allowable_excursion_id, :integer
  end
end
