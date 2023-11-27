class CreateCtSeats < ActiveRecord::Migration
  def change
    create_table :ct_seats do |t|
      t.integer :company_id
      t.string :number, limit: 10

      t.timestamps
    end
  end
end
