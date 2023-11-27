class CreateAirlineRateAdditionalCharges < ActiveRecord::Migration
  def self.up
    create_table :airline_rate_additional_charges do |t|
      t.integer :airline_rate_publication_id
      t.string :description
      t.text :rule

      t.userstamps
      t.timestamps
    end
  end

  def self.down
    drop_table :airline_rate_additional_charges
  end
end
