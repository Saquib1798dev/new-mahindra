class CreateCtShifts < ActiveRecord::Migration
  def change
    create_table :ct_shifts do |t|
      t.integer :company_id
      t.string :name

      t.timestamps
    end
  end
end
