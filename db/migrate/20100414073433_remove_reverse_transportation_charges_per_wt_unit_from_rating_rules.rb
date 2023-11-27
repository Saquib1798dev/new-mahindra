class RemoveReverseTransportationChargesPerWtUnitFromRatingRules < ActiveRecord::Migration
  def self.up
    remove_column :rating_rules, :reverse_transportation_charges_per_wt_unit
  end

  def self.down
    add_column :rating_rules, :reverse_transportation_charges_per_wt_unit, :float
  end
end
