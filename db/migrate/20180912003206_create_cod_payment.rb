class CreateCodPayment < ActiveRecord::Migration
  def up
  	create_table :cod_payment do |t|
  		t.integer :lr_id
      t.decimal :amount, :precision => 12, :scale => 3
      t.boolean :is_payment_received
      t.integer :sequence_number
      t.datetime :payment_date
      t.string  :payment_mode
      t.string 	:ref1
      t.string 	:ref1_name
      t.string 	:ref2
      t.string 	:ref2_name
      t.string 	:ref3
      t.string 	:ref3_name
      t.userstamps
      t.timestamps
    end
  end

  def down
  	drop_table :cod_payment
  end
end
