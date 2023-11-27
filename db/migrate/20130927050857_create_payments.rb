class CreatePayments < ActiveRecord::Migration
  def self.up
    create_table :payments do |t|
      t.string       :payment_entity_type, :limit => 40
      t.integer      :payment_entity_id
      t.decimal      :amount, :precision => 12, :scale => 3
      t.integer      :sequence_number
      t.string       :notes
      t.userstamps
      t.timestamps
    end
  end

  def self.down
    drop_table :payments
  end
end
