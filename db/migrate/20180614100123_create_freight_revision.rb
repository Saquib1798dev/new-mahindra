class CreateFreightRevision < ActiveRecord::Migration
  def self.up
    create_table :freight_charge_revisions do |t|
      t.integer  :contract_id
      t.string   :name
      t.datetime :effective_date
      t.string   :uom, 			:default   => RatingRule::ABSOLUTE
      t.string   :charge_sign, 	:default   => '+'
      t.decimal  :charge, 		:precision => 12, :scale => 3
      t.text     :notes
      t.userstamps
      t.timestamps
    end
  end

  def self.down
    drop_table :freight_charge_revisions
  end
end
