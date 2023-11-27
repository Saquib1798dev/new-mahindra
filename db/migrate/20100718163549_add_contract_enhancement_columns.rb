class AddContractEnhancementColumns < ActiveRecord::Migration
  def self.up
    add_column :contracts, :gc_or_lr_charge, :float
    add_column :contracts, :notes, :text
    add_column :contracts, :credit_days, :integer
    add_column :contracts, :is_shipper_risk, :boolean, :default => false
    
    add_column :rating_rules, :detention_charges, :float
    add_column :rating_rules, :number_of_free_detention_days, :integer

    add_column :lane_services, :transit_days, :integer
  end

  def self.down
    remove_column :contracts, :gc_or_lr_charge
    remove_column :contracts, :notes
    remove_column :contracts, :credit_days
    remove_column :contracts, :is_shipper_risk
    
    remove_column :rating_rules, :detention_charges
    remove_column :rating_rules, :number_of_free_detention_days

    remove_column :lane_services, :transit_days
  end
end
